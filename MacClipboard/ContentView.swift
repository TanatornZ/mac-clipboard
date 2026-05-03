import SwiftUI
import Carbon

struct ContentView: View {

    // MARK: - Dependencies

    @ObservedObject var clipboardManager: ClipboardManager
    @ObservedObject var settings: ClipboardSettings

    /// Called when the user selects an item.  The caller (AppDelegate) closes
    /// the popover and re-activates the previous application.
    var onItemSelected: ((ClipboardItem) -> Void)? = nil

    // MARK: - Local State

    @State private var searchText       = ""
    @State private var selectedItemID: UUID? = nil
    @State private var showPreferences  = false

    // MARK: - Computed

    /// All items in display order: pinned first (preserving insertion order
    /// within the group), then unpinned items (newest first).
    private var filteredItems: [ClipboardItem] {
        let source: [ClipboardItem]
        if searchText.isEmpty {
            source = clipboardManager.items
        } else {
            source = clipboardManager.items.filter {
                $0.displayText.localizedCaseInsensitiveContains(searchText)
            }
        }
        let pinned   = source.filter(\.isPinned)
        let unpinned = source.filter { !$0.isPinned }
        return pinned + unpinned
    }

    private var pinnedItems:  [ClipboardItem] { filteredItems.filter(\.isPinned) }
    private var regularItems: [ClipboardItem] { filteredItems.filter { !$0.isPinned } }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            headerView
            searchBar
            Divider()
            listOrEmptyView
            footerView
        }
        .frame(width: 340, height: 500)
        .background(Color(NSColor.windowBackgroundColor))
        // Invisible view that installs the local key-event monitor.
        .background(
            KeyboardHandlerView(
                selectedItemID: $selectedItemID,
                items: filteredItems,
                onConfirm: { item in onItemSelected?(item) }
            )
        )
        // Preferences popover anchored to the gear button.
        .popover(isPresented: $showPreferences, arrowEdge: .top) {
            PreferencesView(settings: settings)
        }
        // Clear stale selection when the filtered list changes.
        .onChange(of: filteredItems.map(\.id)) { ids in
            if let sel = selectedItemID, !ids.contains(sel) {
                selectedItemID = nil
            }
        }
    }

    // MARK: - Subviews

    private var headerView: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.on.clipboard.fill")
                .foregroundColor(.accentColor)
            Text("Clipboard History")
                .font(.headline)
            Spacer()
            // Preferences gear
            Button {
                showPreferences.toggle()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help("Preferences")
            // Clear all
            Button("Clear All") {
                clipboardManager.clearAll()
                searchText    = ""
                selectedItemID = nil
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .disabled(clipboardManager.items.isEmpty)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var searchBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.subheadline)
            TextField("Search…", text: $searchText)
                .textFieldStyle(.plain)
                .font(.subheadline)
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.subheadline)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
    }

    @ViewBuilder
    private var listOrEmptyView: some View {
        if filteredItems.isEmpty {
            emptyStateView
        } else {
            ScrollViewReader { proxy in
                List {
                    if !pinnedItems.isEmpty {
                        Section {
                            ForEach(pinnedItems) { item in rowView(for: item) }
                        } header: {
                            sectionHeader("Pinned")
                        }
                        Section {
                            ForEach(regularItems) { item in rowView(for: item) }
                        } header: {
                            sectionHeader("Recent")
                        }
                    } else {
                        ForEach(regularItems) { item in rowView(for: item) }
                    }
                }
                .listStyle(.plain)
                // Scroll to the top whenever a new item is prepended to the list.
                // `filteredItems.first?.id` changes only when the leading element
                // is replaced (new capture), not when items are deleted or filtered.
                .onChange(of: filteredItems.first?.id) { firstID in
                    guard let id = firstID else { return }
                    withAnimation {
                        proxy.scrollTo(id, anchor: .top)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func rowView(for item: ClipboardItem) -> some View {
        ClipboardItemRow(
            item: item,
            isSelected: selectedItemID == item.id,
            onCopy: { onItemSelected?(item) },
            onPin: { withAnimation(.easeInOut(duration: 0.2)) {
                clipboardManager.togglePin(item)
            }},
            onDelete: { clipboardManager.remove(item) }
        )
        .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
        .listRowSeparator(.visible)
        .onTapGesture { selectedItemID = item.id }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption)
            .foregroundColor(.secondary)
            .textCase(nil)
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 36, weight: .light))
                .foregroundColor(.secondary)
            Text(searchText.isEmpty
                 ? "No clipboard history yet"
                 : "No results for \"\(searchText)\"")
                .font(.callout)
                .foregroundColor(.secondary)
            if !searchText.isEmpty {
                Text("Copy something to get started, or clear the search.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var footerView: some View {
        HStack {
            Text("⌘⇧V to open / close  ·  ↑↓ navigate  ·  ↵ paste")
                .font(.caption2)
                .foregroundColor(.secondary)
            Spacer()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Color(NSColor.windowBackgroundColor))
    }
}
