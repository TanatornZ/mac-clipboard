import SwiftUI

enum ClipboardFocus: Hashable {
    case search, clearSearch, clearNoResults, preferences, clearHistory, quit
    case copy(UUID), pin(UUID), remove(UUID)
}

struct ContentView: View {
    static let panelSize = CGSize(width: 380, height: 500)

    @ObservedObject var clipboardManager: ClipboardManager
    @ObservedObject var settings: ClipboardSettings
    var onItemSelected: (ClipboardItem) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var focus: ClipboardFocus?
    @State private var searchText = ""
    @State private var selectedItemID: UUID?
    @State private var showPreferences = false

    private var palette: ClipboardPalette { ClipboardPalette(scheme: colorScheme) }

    var body: some View {
        let visibleItems = clipboardManager.history(matching: searchText)

        VStack(spacing: 0) {
            header
            searchBar
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            if visibleItems.isEmpty {
                emptyState
            } else {
                history(visibleItems)
            }
            footer
        }
        .frame(width: Self.panelSize.width, height: Self.panelSize.height)
        .background(palette.panel)
        .foregroundColor(palette.ink)
        .background(
            KeyboardHandlerView(
                selectedItemID: $selectedItemID,
                items: visibleItems,
                isEnabled: !showPreferences && (focus == nil || focus == .search),
                onConfirm: onItemSelected
            )
        )
        .onChange(of: visibleItems.map(\.id)) { ids in
            if let selectedItemID = selectedItemID, !ids.contains(selectedItemID) {
                self.selectedItemID = nil
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "doc.on.clipboard.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(palette.indigo)
                .accessibilityHidden(true)
            Text("Clipboard history")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                showPreferences.toggle()
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(ClipboardIconButtonStyle(palette: palette, isFocused: focus == .preferences))
            .focused($focus, equals: .preferences)
            .help("Preferences")
            .accessibilityLabel("Preferences")
            .popover(isPresented: $showPreferences, arrowEdge: .top) {
                PreferencesView(settings: settings)
            }

            Button("Clear All") {
                clipboardManager.clearAll()
                searchText = ""
                selectedItemID = nil
            }
            .buttonStyle(ClipboardTextButtonStyle(palette: palette, isFocused: focus == .clearHistory))
            .focused($focus, equals: .clearHistory)
            .disabled(clipboardManager.items.isEmpty)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }

    private var searchBar: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(palette.slate)
                .accessibilityHidden(true)
            TextField(
                "Search clips",
                text: $searchText,
                prompt: Text("Search clips").foregroundColor(palette.slate)
            )
            .textFieldStyle(.plain)
            .focused($focus, equals: .search)
            .accessibilityLabel("Search clips")
            if !searchText.isEmpty {
                Button(action: clearSearch) {
                    Image(systemName: "xmark")
                }
                .buttonStyle(ClipboardIconButtonStyle(palette: palette, isFocused: focus == .clearSearch))
                .focused($focus, equals: .clearSearch)
                .accessibilityLabel("Clear search")
                .help("Clear search")
            }
        }
        .font(.system(size: 13))
        .padding(.leading, 10)
        .padding(.trailing, 4)
        .frame(height: 36)
        .background(palette.frost, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(focus == .search ? palette.indigo : palette.rule, lineWidth: focus == .search ? 2 : 1)
                .allowsHitTesting(false)
        )
    }

    private func history(_ items: [ClipboardItem]) -> some View {
        let firstPinnedID = items.first(where: \.isPinned)?.id
        let firstRecentID = items.first { !$0.isPinned }?.id

        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            if item.id == firstPinnedID {
                                groupTitle("Pinned")
                            }
                            if item.id == firstRecentID {
                                groupTitle("Recent")
                            }
                            ClipboardItemRow(
                                item: item,
                                isSelected: selectedItemID == item.id,
                                palette: palette,
                                focus: $focus,
                                onCopy: { onItemSelected(item) },
                                onPin: { clipboardManager.togglePin(item) },
                                onDelete: { clipboardManager.remove(item) }
                            )
                        }
                        .id(item.id)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
            }
            .onChange(of: selectedItemID) { id in
                if let id = id {
                    proxy.scrollTo(id)
                }
            }
            .onChange(of: clipboardManager.items.first?.id) { id in
                if let id = id, selectedItemID == nil, items.contains(where: { $0.id == id }) {
                    proxy.scrollTo(id)
                }
            }
        }
    }

    private func groupTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(palette.slate)
            .padding(.top, 4)
            .padding(.leading, 4)
            .accessibilityAddTraits(.isHeader)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: searchText.isEmpty ? "tray" : "magnifyingglass")
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(palette.indigo)
                .accessibilityHidden(true)
            Text(searchText.isEmpty ? "No clipboard history yet" : "No matching clips")
                .font(.headline)
            if searchText.isEmpty {
                Text("Copy text or an image to see it here.")
                    .font(.subheadline)
                    .foregroundColor(palette.slate)
            } else {
                Button("Clear search", action: clearSearch)
                    .buttonStyle(ClipboardTextButtonStyle(palette: palette, isFocused: focus == .clearNoResults))
                    .focused($focus, equals: .clearNoResults)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(14)
    }

    private func clearSearch() {
        searchText = ""
        focus = .search
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Rectangle().fill(palette.rule).frame(height: 1)
            HStack(spacing: 10) {
                shortcut("⌘⇧V", label: "History", accessibility: "Command Shift V opens or closes history")
                shortcut("↑↓", label: "Move", accessibility: "Up and down arrows move selection")
                shortcut("↵", label: "Copy", accessibility: "Return copies the selected clip")
                Spacer(minLength: 0)
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(ClipboardTextButtonStyle(palette: palette, isFocused: focus == .quit))
                .focused($focus, equals: .quit)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
        }
    }

    private func shortcut(_ keys: String, label: String, accessibility: String) -> some View {
        HStack(spacing: 4) {
            Text(keys)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(palette.ink)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(palette.frost, in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(palette.rule))
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(palette.slate)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
    }
}

struct ClipboardPalette {
    let scheme: ColorScheme

    var panel: Color { color(0xffffff, 0x24243b) }
    var frost: Color { color(0xf8f9fd, 0x2e2e49) }
    var ink: Color { color(0x202037, 0xf3f3fc) }
    var slate: Color { color(0x555671, 0xbfc0d5) }
    var lavender: Color { color(0xeeeeff, 0x3d3c61) }
    var selection: Color { color(0xdddfff, 0x484877) }
    var indigo: Color { color(0x3a36a6, 0xb9bbff) }
    var rule: Color { color(0xdfe0eb, 0x555671) }

    private func color(_ light: UInt32, _ dark: UInt32) -> Color {
        let rgb = scheme == .dark ? dark : light
        return Color(
            red: Double((rgb >> 16) & 0xff) / 255,
            green: Double((rgb >> 8) & 0xff) / 255,
            blue: Double(rgb & 0xff) / 255
        )
    }
}

struct ClipboardIconButtonStyle: ButtonStyle {
    let palette: ClipboardPalette
    var isFocused = false
    var isActive = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(isActive || isFocused ? palette.indigo : palette.slate)
            .frame(width: 28, height: 28)
            .background(configuration.isPressed ? palette.lavender : Color.clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(isFocused ? palette.indigo : .clear))
            .contentShape(Rectangle())
    }
}

struct ClipboardTextButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    let palette: ClipboardPalette
    var isFocused = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(isEnabled ? palette.indigo : palette.slate)
            .opacity(isEnabled ? 1 : 0.55)
            .padding(.horizontal, 6)
            .frame(minHeight: 28)
            .background(configuration.isPressed ? palette.lavender : Color.clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(isFocused ? palette.indigo : .clear))
            .contentShape(Rectangle())
    }
}
