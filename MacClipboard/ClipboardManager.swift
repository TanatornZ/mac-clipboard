import Foundation
import AppKit
import Combine

/// Polls `NSPasteboard` for changes and maintains clipboard history.
///
/// - Supports plain text and images.
/// - Deduplicates consecutive identical text copies.
/// - Limits history to `maxItems` entries.
final class ClipboardManager: ObservableObject {

    // MARK: - Published State

    /// Clipboard history, newest entry first.
    @Published private(set) var items: [ClipboardItem] = []

    // MARK: - Configuration

    /// Maximum number of entries kept in memory.
    let maxItems = 50

    // MARK: - Private State

    private var lastChangeCount: Int
    private var timer: Timer?

    // MARK: - Init / Deinit

    init() {
        lastChangeCount = NSPasteboard.general.changeCount
        startMonitoring()
    }

    deinit {
        stopMonitoring()
    }

    // MARK: - Monitoring

    func startMonitoring() {
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func checkClipboard() {
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount
        captureCurrentClipboard()
    }

    private func captureCurrentClipboard() {
        let pasteboard = NSPasteboard.general

        // Check for image first — some sources write both an image and a
        // string representation; we prefer the richer type.
        if let images = pasteboard.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
           let image = images.first {
            addItem(ClipboardItem(image: image))
            return
        }

        if let string = pasteboard.string(forType: .string), !string.isEmpty {
            addItem(ClipboardItem(text: string))
        }
    }

    private func addItem(_ item: ClipboardItem) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            // Remove any existing duplicate text entry to bubble it to the top
            if item.contentType == .text, let text = item.text {
                self.items.removeAll { $0.contentType == .text && $0.text == text }
            }

            self.items.insert(item, at: 0)

            // Trim history to the configured limit
            if self.items.count > self.maxItems {
                self.items = Array(self.items.prefix(self.maxItems))
            }
        }
    }

    // MARK: - Actions

    /// Writes `item` back onto the system pasteboard.
    ///
    /// The change count is updated immediately so the polling loop does not
    /// re-add the same content.
    func copyToClipboard(_ item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch item.contentType {
        case .text:
            if let text = item.text {
                pasteboard.setString(text, forType: .string)
            }
        case .image:
            if let image = item.image {
                pasteboard.writeObjects([image])
            }
        }

        lastChangeCount = pasteboard.changeCount
    }

    /// Removes a single item from the history.
    func remove(_ item: ClipboardItem) {
        items.removeAll { $0.id == item.id }
    }

    /// Removes all items from the history.
    func clearAll() {
        items.removeAll()
    }
}
