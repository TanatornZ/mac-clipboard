import AppKit
import Carbon
import SwiftUI

/// Routes history shortcuts only while the history popover is handling keyboard input.
struct KeyboardHandlerView: NSViewRepresentable {
    @Binding var selectedItemID: UUID?
    let items: [ClipboardItem]
    let isEnabled: Bool
    let onConfirm: (ClipboardItem) -> Void

    final class Coordinator {
        var handler: KeyboardHandlerView
        private var monitor: Any?

        init(handler: KeyboardHandlerView) {
            self.handler = handler
        }

        func install(in view: NSView) {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self, weak view] event in
                guard let self = self, let window = view?.window, window.isVisible, event.window === window else {
                    return event
                }
                return self.handler.handle(event)
            }
        }

        func uninstall() {
            if let monitor = monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(handler: self)
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        context.coordinator.install(in: view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.handler = self
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.uninstall()
    }

    func handle(_ event: NSEvent) -> NSEvent? {
        guard isEnabled, !items.isEmpty,
              event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty else {
            return event
        }

        let selectedIndex = items.firstIndex { $0.id == selectedItemID }
        switch Int(event.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter:
            onConfirm(items[selectedIndex ?? 0])
        case kVK_UpArrow:
            selectedItemID = items[selectedIndex.map { max(0, $0 - 1) } ?? (items.count - 1)].id
        case kVK_DownArrow:
            selectedItemID = items[selectedIndex.map { min(items.count - 1, $0 + 1) } ?? 0].id
        default:
            return event
        }
        return nil
    }
}
