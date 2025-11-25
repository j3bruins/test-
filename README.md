# JournalApp

A beautiful, native journal application for macOS and iOS built with SwiftUI and SwiftData.

## Features

### Core Functionality
- **Create & Edit Entries**: Write journal entries with titles and rich text content
- **Mood Tracking**: Tag each entry with your current mood using emoji indicators
- **Favorites**: Mark important entries as favorites for quick access
- **Tags**: Organize entries with custom tags for easy categorization
- **Search**: Full-text search across titles, content, and tags
- **Persistent Storage**: Automatic saving with SwiftData

### Mood Options
The app supports 10 different moods:
- 😊 Happy
- 😢 Sad
- 🤩 Excited
- 😠 Angry
- 😰 Anxious
- 😌 Calm
- 😐 Neutral
- 🙏 Grateful
- 😴 Tired
- ⚡️ Energetic

### Platform-Specific Features

#### macOS
- Split-view interface with sidebar navigation
- Optimized window sizing (1000x700 default)
- Full keyboard navigation support
- Native macOS toolbar integration

#### iOS
- Navigation stack interface optimized for touch
- Pull-to-refresh functionality
- Swipe gestures for navigation
- Large title navigation bars
- Support for iPhone and iPad

## Requirements

- **macOS**: macOS 14.0 (Sonoma) or later
- **iOS**: iOS 17.0 or later
- **Xcode**: Xcode 15.0 or later
- **Swift**: Swift 5.9 or later

## Installation

### Opening the Project

1. Clone this repository
2. Navigate to the `JournalApp` directory
3. Open `JournalApp.xcodeproj` in Xcode
4. Select your target device (Mac, iPhone, or iPad simulator)
5. Click Run (⌘R) to build and launch

### Building for macOS

1. In Xcode, select "My Mac" as the build destination
2. Click Run or press ⌘R
3. The app will launch on your Mac

### Building for iOS

1. In Xcode, select an iOS simulator or connected device
2. Click Run or press ⌘R
3. The app will launch on your selected device

## Usage

### Creating a New Entry

1. Click the "New Entry" button (pencil icon) in the toolbar
2. Enter a title for your entry
3. Write your content in the text editor
4. Select your current mood from the picker
5. Add tags by typing and pressing "Add" or Enter
6. Toggle "Mark as Favorite" if desired
7. Click "Save" to store your entry

### Viewing Entries

- **macOS**: Click any entry in the sidebar to view details in the main pane
- **iOS**: Tap any entry to navigate to the detail view

### Editing Entries

1. Select an entry to view its details
2. Click the "Edit" button (pencil icon) in the toolbar
3. Make your changes
4. Click "Save" to update

### Searching and Filtering

- Use the search bar to find entries by title, content, or tags
- Click the filter button to:
  - Filter by specific mood
  - Show only favorite entries

### Managing Tags

- Add tags when creating or editing an entry
- Remove tags by clicking the X button on each tag
- Search by tags using the search bar (type the tag name)

## Project Structure

```
JournalApp/
├── JournalApp.xcodeproj/       # Xcode project file
│   └── project.pbxproj
└── JournalApp/                 # Source code
    ├── JournalAppApp.swift     # Main app entry point
    ├── JournalEntry.swift      # Data model
    ├── ContentView.swift       # Main content view
    ├── JournalListView.swift   # List of entries
    ├── JournalEditorView.swift # Entry editor
    ├── JournalDetailView.swift # Entry detail view
    └── Assets.xcassets/        # App assets
        ├── AppIcon.appiconset/
        └── AccentColor.colorset/
```

## Architecture

### Data Model
The app uses **SwiftData** for data persistence with a single model:
- `JournalEntry`: Represents a journal entry with title, content, mood, tags, timestamps, and favorite status

### Views
- **ContentView**: Root view that adapts to platform (split view on macOS, navigation stack on iOS)
- **JournalListView**: Displays all entries with search and filter capabilities
- **JournalEditorView**: Form for creating and editing entries
- **JournalDetailView**: Read-only view of entry content with edit option

### Key Technologies
- **SwiftUI**: Modern declarative UI framework
- **SwiftData**: Native data persistence
- **Platform-specific adaptations**: Conditional compilation for macOS vs iOS

## Features in Detail

### Data Persistence
All journal entries are automatically saved using SwiftData. Data persists across app launches and is stored locally on your device.

### Search Functionality
The search feature searches through:
- Entry titles
- Entry content
- All tags
- Case-insensitive matching

### Mood Tracking
Each entry can be tagged with a mood, which appears as:
- An emoji in the list view
- A labeled selection in the detail view
- A filterable attribute

### Tag System
- Custom tags for organization
- Flow layout for optimal space usage
- Quick filtering by tag
- Visual tag indicators with color

## Customization

### Adding New Moods
Edit `JournalEntry.swift:38-48` to modify the `moodEmoji` dictionary:

```swift
static var moodEmoji: [String: String] = [
    "yourMood": "😀",
    // ... other moods
]
```

### Changing Color Theme
Modify `Assets.xcassets/AccentColor.colorset/Contents.json` to set a custom accent color.

## Troubleshooting

### Build Errors
- Ensure you're using Xcode 15.0 or later
- Verify macOS/iOS deployment targets match your system
- Clean build folder (⌘⇧K) and rebuild

### Data Not Persisting
- Check app permissions in System Settings
- SwiftData automatically handles persistence
- Data is stored in app's container directory

## Future Enhancements

Potential features for future versions:
- Cloud sync via iCloud
- Export entries as PDF or text
- Entry templates
- Calendar view
- Photo attachments
- Dark mode customization
- Password protection
- Rich text formatting

## License

This project is open source and available for personal and educational use.

## Contributing

Feel free to submit issues, fork the repository, and create pull requests for any improvements.
