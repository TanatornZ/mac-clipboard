import SwiftUI

struct ContentView: View {

    // MARK: - Dependencies

    @ObservedObject var clipboardManager: ClipboardManager

    /// Called when the user selects an item.  The caller (AppDelegate) closes
    /// the popover and re-activates the previous application.
    var onItemSelected: ((ClipboardItem) -> Void)? = nil

    // MARK: - Local State

    @State private var searchText = ""

    // MARK: - Computed

    private var filteredItems: [ClipboardItem] {
        guard !searchText.isEmpty else { return clipboardManager.items }
        return clipboardManager.items.filter {
            $0.displayText.localizedCaseInsensitiveContains(searchText)
        }
    }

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
    }

    // MARK: - Subviews

    private var headerView: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.on.clipboard.fill")
                .foregroundColor(.accentColor)
            Text("Clipboard History")
                .font(.headline)
            Spacer()
            Button("Clear All") {
                clipboardManager.clearAll()
                searchText = ""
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
            List(filteredItems) { item in
                ClipboardItemRow(item: item) {
                    onItemSelected?(item)
                } onDelete: {
                    clipboardManager.remove(item)
                }
                .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                .listRowSeparator(.visible)
            }
            .listStyle(.plain)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 36, weight: .light))
                .foregroundColor(.secondary)
            Text(searchText.isEmpty ? "No clipboard history yet" : "No results for \"\(searchText)\"")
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
            Text("⌘⇧V to open / close")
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
