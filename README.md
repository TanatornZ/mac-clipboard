# MacClipboard

A lightweight macOS clipboard manager built with SwiftUI that lives in the menu bar.

## Features

| Feature | Details |
|---|---|
| **Global hotkey** | Press **⌘ ⇧ V** from any application to open the clipboard history panel |
| **Text history** | Captures every text copy, deduplicates entries, stores up to 50 items (configurable) |
| **Image support** | Captures copied images and shows a thumbnail preview |
| **Search** | Filter history instantly with the search bar |
| **Quick paste** | Click any item to copy it back to the clipboard; focus is automatically returned to the previous application so you can paste straight away |
| **Persistence** | History is saved to disk and restored on next launch — text stored as JSON, images as PNG files in Application Support |
| **Pinned items** | Star ★ any entry to pin it; pinned items stay at the top and are never auto-removed by the history limit |
| **Preferences** | Click the ⚙ gear icon to configure the history limit (10–500 items) and poll interval (0.25–5 s); settings are stored in UserDefaults |
| **Keyboard navigation** | Use **↑ / ↓** to move through the list and **↵ Return** to paste the highlighted item — no mouse required |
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
| Pin / unpin item | Hover over a row and press the **★ star** button |
| Delete item from history | Hover over a row and press the **trash** button |
| Keyboard navigation | **↑ / ↓** to move selection, **↵** to copy & paste selected item |
| Clear all history | Click **Clear All** in the top-right corner |
| Open preferences | Click the **⚙** gear icon in the header |
| Quit | Right-click the menu-bar icon → **Quit MacClipboard**, or press **Quit** in the panel footer |

## Persistence

History is written to `~/Library/Application Support/MacClipboard/`:

```
MacClipboard/
├── history.json    – item metadata (text content, timestamps, pin state)
└── Images/
    └── <uuid>.png  – one PNG per captured image
```

Data is loaded on startup and saved automatically in the background whenever the history changes. A final flush is performed on quit.

## Project Structure

```
MacClipboard/
├── MacClipboardApp.swift       – App entry point (@main)
├── AppDelegate.swift           – Status-bar item, NSPopover, hotkey wiring
├── ClipboardItem.swift         – Model (text / image, isPinned, PersistedItem DTO)
├── ClipboardManager.swift      – NSPasteboard polling, history management, persistence
├── ClipboardSettings.swift     – UserDefaults-backed observable settings (maxItems, pollInterval)
├── PersistenceManager.swift    – Save/load JSON catalog + PNG images in Application Support
├── HotkeyManager.swift         – Global hotkey via Carbon RegisterEventHotKey
├── ContentView.swift           – Main SwiftUI list with search, sections, keyboard nav & preferences popover
├── ClipboardItemRow.swift      – Row view with thumbnail / text preview, pin button, selection highlight
├── PreferencesView.swift       – Inline preferences panel (history limit, poll interval)
├── KeyboardHandlerView.swift   – NSViewRepresentable local key-event monitor (↑ ↓ ↵)
├── Assets.xcassets/            – App icon
└── Info.plist                  – LSUIElement = YES (hides Dock icon)
```

## Architecture

```
NSPasteboard ──poll──▶ ClipboardManager ──@Published items──▶ ContentView
                              │                                      │
                       PersistenceManager                   ClipboardItemRow (×N)
                       (load on init,                               │
                        save on change)               KeyboardHandlerView
                                                      (local key monitor)
AppDelegate ◀──onItemSelected──────────────────────────────────────┘
     │
     ├── NSStatusItem  (menu-bar icon, left-click shows popover)
     ├── NSPopover     (hosts ContentView via NSHostingController)
     ├── ClipboardSettings  (UserDefaults, shared with ContentView/PreferencesView)
     └── HotkeyManager (⌘⇧V → togglePopover)
```
