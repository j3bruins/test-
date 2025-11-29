import Foundation
import CryptoKit
import Security
import LocalAuthentication

/// HIPAA-compliant encryption service using AES-256-GCM
/// Implements zero-knowledge architecture where data is encrypted locally
final class EncryptionService {
    static let shared = EncryptionService()

    private let keychain = KeychainManager.shared
    private let encryptionKeyTag = "com.zenith.encryption.master"
    private let saltKeyTag = "com.zenith.encryption.salt"

    private init() {}

    // MARK: - Key Management

    /// Generate or retrieve the master encryption key
    private func getMasterKey() throws -> SymmetricKey {
        if let existingKeyData = keychain.retrieve(key: encryptionKeyTag) {
            return SymmetricKey(data: existingKeyData)
        }

        // Generate new 256-bit key
        let newKey = SymmetricKey(size: .bits256)
        let keyData = newKey.withUnsafeBytes { Data($0) }

        guard keychain.store(data: keyData, key: encryptionKeyTag) else {
            throw EncryptionError.keyGenerationFailed
        }

        return newKey
    }

    /// Get or create salt for key derivation
    private func getSalt() throws -> Data {
        if let existingSalt = keychain.retrieve(key: saltKeyTag) {
            return existingSalt
        }

        var salt = Data(count: 32)
        let result = salt.withUnsafeMutableBytes {
            SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!)
        }

        guard result == errSecSuccess else {
            throw EncryptionError.saltGenerationFailed
        }

        guard keychain.store(data: salt, key: saltKeyTag) else {
            throw EncryptionError.saltGenerationFailed
        }

        return salt
    }

    // MARK: - Encryption

    /// Encrypt data using AES-256-GCM
    func encrypt(_ data: Data) throws -> Data {
        let key = try getMasterKey()

        // Generate random nonce
        let nonce = AES.GCM.Nonce()

        // Encrypt
        let sealedBox = try AES.GCM.seal(data, using: key, nonce: nonce)

        guard let combined = sealedBox.combined else {
            throw EncryptionError.encryptionFailed
        }

        return combined
    }

    /// Encrypt string data
    func encrypt(_ string: String) throws -> Data {
        guard let data = string.data(using: .utf8) else {
            throw EncryptionError.invalidInput
        }
        return try encrypt(data)
    }

    // MARK: - Decryption

    /// Decrypt data using AES-256-GCM
    func decrypt(_ encryptedData: Data) throws -> Data {
        let key = try getMasterKey()

        let sealedBox = try AES.GCM.SealedBox(combined: encryptedData)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)

        return decryptedData
    }

    /// Decrypt to string
    func decryptToString(_ encryptedData: Data) throws -> String {
        let decryptedData = try decrypt(encryptedData)
        guard let string = String(data: decryptedData, encoding: .utf8) else {
            throw EncryptionError.decryptionFailed
        }
        return string
    }

    // MARK: - Secure Hashing

    /// Generate SHA-256 hash
    func hash(_ data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }

    func hash(_ string: String) -> String {
        guard let data = string.data(using: .utf8) else { return "" }
        return hash(data)
    }

    // MARK: - Key Derivation

    /// Derive key from password using HKDF
    func deriveKey(from password: String, purpose: String) throws -> SymmetricKey {
        let salt = try getSalt()

        guard let passwordData = password.data(using: .utf8),
              let purposeData = purpose.data(using: .utf8) else {
            throw EncryptionError.invalidInput
        }

        let derivedKey = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: passwordData),
            salt: salt,
            info: purposeData,
            outputByteCount: 32
        )

        return derivedKey
    }

    // MARK: - Secure Deletion

    /// Securely wipe all encryption keys (for account deletion)
    func securelyDeleteAllKeys() -> Bool {
        let keyDeleted = keychain.delete(key: encryptionKeyTag)
        let saltDeleted = keychain.delete(key: saltKeyTag)
        return keyDeleted && saltDeleted
    }

    // MARK: - Biometric Authentication

    /// Check if biometric authentication is available
    func isBiometricAvailable() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    /// Authenticate with biometrics before accessing sensitive data
    func authenticateWithBiometrics(reason: String) async throws -> Bool {
        let context = LAContext()

        return try await withCheckedThrowingContinuation { continuation in
            context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            ) { success, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: success)
                }
            }
        }
    }
}

// MARK: - Keychain Manager

final class KeychainManager {
    static let shared = KeychainManager()

    private let service = "com.zenith.app"

    private init() {}

    func store(data: Data, key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // Delete existing item if present
        SecItemDelete(query as CFDictionary)

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    func retrieve(key: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess else { return nil }
        return result as? Data
    }

    func delete(key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    func deleteAll() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

// MARK: - Errors

enum EncryptionError: Error, LocalizedError {
    case keyGenerationFailed
    case saltGenerationFailed
    case encryptionFailed
    case decryptionFailed
    case invalidInput
    case biometricFailed

    var errorDescription: String? {
        switch self {
        case .keyGenerationFailed:
            return "Failed to generate encryption key"
        case .saltGenerationFailed:
            return "Failed to generate salt"
        case .encryptionFailed:
            return "Failed to encrypt data"
        case .decryptionFailed:
            return "Failed to decrypt data"
        case .invalidInput:
            return "Invalid input data"
        case .biometricFailed:
            return "Biometric authentication failed"
        }
    }
}

// MARK: - Secure Data Wrapper

@propertyWrapper
struct Encrypted {
    private var encryptedData: Data?
    private let encryption = EncryptionService.shared

    var wrappedValue: String? {
        get {
            guard let data = encryptedData else { return nil }
            return try? encryption.decryptToString(data)
        }
        set {
            if let newValue = newValue {
                encryptedData = try? encryption.encrypt(newValue)
            } else {
                encryptedData = nil
            }
        }
    }

    init(wrappedValue: String? = nil) {
        if let value = wrappedValue {
            self.encryptedData = try? encryption.encrypt(value)
        }
    }
}
