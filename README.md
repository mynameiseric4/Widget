# SPL Bulk Holds

An iOS app to place bulk holds at the Seattle Public Library.

## Features

- **Import book lists** from a `.txt` or `.csv` file (one book per line, or `Title, Author` format)
- **Add books manually** one at a time
- **Place all holds at once** with a single tap — no more doing them one by one
- **Live progress tracking** showing the status of each book (searching, hold placed, not found, etc.)

## How to Use

1. **Sign in** with your SPL library card number and PIN
2. **Add books** via file import or manual entry
3. Tap **Place Holds** and watch the queue process

## File Format

Plain text (`.txt`) or comma-separated (`.csv`):

```
The Great Gatsby
Dune, Frank Herbert
Project Hail Mary, Andy Weir
A Little Life
```

## How It Works

The app authenticates with [seattle.bibliocommons.com](https://seattle.bibliocommons.com) using your library card and PIN, then searches for each book and places a hold — the same actions you would take manually in your browser, automated.

## Requirements

- iOS 17.0+
- Xcode 15+
- Seattle Public Library card

## Project Structure

```
LibraryApp/
├── LibraryAppApp.swift       # App entry point
├── ContentView.swift         # Root view / tab bar
├── LoginView.swift           # SPL login screen
├── BookListView.swift        # Book list management
├── HoldProgressView.swift    # Hold queue and results
├── LibraryService.swift      # SPL network layer
├── BookListParser.swift      # File import parser
├── Models.swift              # Data models
└── AppState.swift            # Shared app state
```
