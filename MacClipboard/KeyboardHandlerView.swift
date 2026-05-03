import AppKit
import Carbon
import SwiftUI

/// An invisible `NSViewRepresentable` that installs a local key-event monitor
/// for the clipboard history panel.
///
/// Intercepted keys (↑ ↓ Return) are consumed (the handler returns `nil`);
/// all other keys are passed through so the search field keeps working.
struct KeyboardHandlerView: NSViewRepresentable {

    // MARK: - Inputs

    @Binding var selectedItemID: UUID?
    /// All items in display order (pinned first, then regular).
    let items: [ClipboardItem]
    /// Called when the user confirms a selection with Return / Enter.
    let onConfirm: (ClipboardItem) -> Void

    // MARK: - Coordinator

    final class Coordinator {

        // Keep mutable references so the monitor always sees fresh values.
        var selectedItemID: Binding<UUID?>
        var items: [ClipboardItem]
        var onConfirm: (ClipboardItem) -> Void
        private var monitor: Any?

        init(selectedItemID: Binding<UUID?>,
             items: [ClipboardItem],
             onConfirm: @escaping (ClipboardItem) -> Void) {
            self.selectedItemID = selectedItemID
            self.items          = items
            self.onConfirm      = onConfirm
        }

        func install() {
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.handle(event: event) ?? event
            }
        }

        func uninstall() {
            if let m = monitor {
                NSEvent.removeMonitor(m)
                monitor = nil
            }
        }

        private func handle(event: NSEvent) -> NSEvent? {
            switch Int(event.keyCode) {
            case kVK_Return, kVK_ANSI_KeypadEnter:
                if let id   = selectedItemID.wrappedValue,
                   let item = items.first(where: { $0.id == id }) {
                    onConfirm(item)
                } else if let first = items.first {
                    // Nothing selected yet — confirm the first visible item.
                    onConfirm(first)
                }
                return nil

            case kVK_UpArrow:
                selectedItemID.wrappedValue = movingSelection(by: -1)
                return nil

            case kVK_DownArrow:
                selectedItemID.wrappedValue = movingSelection(by: +1)
                return nil

            default:
                return event
            }
        }

        /// Returns the UUID that results from moving the current selection by
        /// `delta` positions (+1 = down, –1 = up).  Clamps at the list edges.
        private func movingSelection(by delta: Int) -> UUID? {
            guard !items.isEmpty else { return nil }
            guard let current = selectedItemID.wrappedValue,
                  let idx = items.firstIndex(where: { $0.id == current }) else {
                // No current selection: jump to first (↓) or last (↑).
                return delta > 0 ? items.first?.id : items.last?.id
            }
            let newIdx = (idx + delta).clamped(to: 0...(items.count - 1))
            guard newIdx < items.count else { return items.last?.id }
            return items[newIdx].id
        }
    }

    // MARK: - NSViewRepresentable

    func makeCoordinator() -> Coordinator {
        Coordinator(selectedItemID: $selectedItemID,
                    items: items,
                    onConfirm: onConfirm)
    }

    func makeNSView(context: Context) -> NSView {
        context.coordinator.install()
        return NSView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        // Keep coordinator's copies fresh on every SwiftUI render pass.
        context.coordinator.selectedItemID = $selectedItemID
        context.coordinator.items          = items
        context.coordinator.onConfirm      = onConfirm
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.uninstall()
    }
}

// MARK: - Comparable clamping helper

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
