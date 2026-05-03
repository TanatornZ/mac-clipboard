# MacClipboard

A lightweight macOS clipboard manager built with SwiftUI that lives in the menu bar.

## Features

| Feature | Details |
|---|---|
| **Global hotkey** | Press **⌘ ⇧ V** from any application to open the clipboard history panel |
| **Text history** | Captures every text copy, deduplicates entries, stores up to 50 items |
| **Image support** | Captures copied images and shows a thumbnail preview |
| **Search** | Filter history instantly with the search bar |
| **Quick paste** | Click any item to copy it back to the clipboard; focus is automatically returned to the previous application so you can paste straight away |
| **Menu-bar only** | Runs as a status-bar app — no Dock icon, no main window |

## Requirements

- macOS 12 Monterey or later
- Xcode 14 or later

## Build & Run

```bash
# Clone the repo
git clone https://github.com/TanatornZ/mac-clipboard.git
cd mac-clipboard

# Open in Xcode and run
open MacClipboard.xcodeproj
```

Press **⌘R** in Xcode to build and launch the app.  
A clipboard icon (🗒) will appear in the menu bar.

## Usage

| Action | How |
|---|---|
| Open / close history | **⌘ ⇧ V** (global hotkey) or click the menu-bar icon |
| Copy item to clipboard | Click the row, or hover and press the **copy** button |
| Delete item from history | Hover over a row and press the **trash** button |
| Clear all history | Click **Clear All** in the top-right corner |
| Quit | Right-click the menu-bar icon → **Quit MacClipboard**, or press **Quit** in the panel footer |

## Project Structure

```
MacClipboard/
├── MacClipboardApp.swift     – App entry point (@main)
├── AppDelegate.swift         – Status-bar item, NSPopover, hotkey wiring
├── ClipboardItem.swift       – Model (text / image)
├── ClipboardManager.swift    – NSPasteboard polling, history management
├── HotkeyManager.swift       – Global hotkey via Carbon RegisterEventHotKey
├── ContentView.swift         – Main SwiftUI list with search & footer
├── ClipboardItemRow.swift    – Row view with thumbnail / text preview
├── Assets.xcassets/          – App icon
└── Info.plist                – LSUIElement = YES (hides Dock icon)
```

## Architecture

```
NSPasteboard ──poll 0.5 s──▶ ClipboardManager ──@Published items──▶ ContentView
                                                                           │
                                                                   ClipboardItemRow (×N)
                                                                           │
AppDelegate ◀──onItemSelected──────────────────────────────────────────────┘
     │
     ├── NSStatusItem  (menu-bar icon, left-click shows popover)
     ├── NSPopover     (hosts ContentView via NSHostingController)
     └── HotkeyManager (⌘⇧V → togglePopover)
```
