import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]

    @State private var selectedEntry: JournalEntry?
    @State private var showingEditor = false
    @State private var searchText = ""

    var filteredEntries: [JournalEntry] {
        if searchText.isEmpty {
            return entries
        }
        return entries.filter { entry in
            entry.title.localizedCaseInsensitiveContains(searchText) ||
            entry.content.localizedCaseInsensitiveContains(searchText) ||
            entry.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var body: some View {
        #if os(macOS)
        NavigationSplitView {
            JournalListView(
                entries: filteredEntries,
                selectedEntry: $selectedEntry,
                searchText: $searchText,
                onNew: { showingEditor = true },
                onDelete: deleteEntry
            )
        } detail: {
            if let entry = selectedEntry {
                JournalDetailView(entry: entry, onEdit: {
                    showingEditor = true
                })
            } else {
                ContentUnavailableView(
                    "Select a Journal Entry",
                    systemImage: "book.closed",
                    description: Text("Choose an entry from the list to view its details")
                )
            }
        }
        .sheet(isPresented: $showingEditor) {
            JournalEditorView(entry: selectedEntry, isPresented: $showingEditor)
        }
        #else
        NavigationStack {
            JournalListView(
                entries: filteredEntries,
                selectedEntry: $selectedEntry,
                searchText: $searchText,
                onNew: { showingEditor = true },
                onDelete: deleteEntry
            )
            .navigationDestination(item: $selectedEntry) { entry in
                JournalDetailView(entry: entry, onEdit: {
                    showingEditor = true
                })
            }
        }
        .sheet(isPresented: $showingEditor) {
            JournalEditorView(entry: selectedEntry, isPresented: $showingEditor)
        }
        #endif
    }

    private func deleteEntry(_ entry: JournalEntry) {
        withAnimation {
            if selectedEntry?.id == entry.id {
                selectedEntry = nil
            }
            modelContext.delete(entry)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
