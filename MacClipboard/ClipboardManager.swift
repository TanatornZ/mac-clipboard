import Foundation
import AppKit
import Combine

/// Polls `NSPasteboard` for changes and maintains clipboard history.
///
/// - Supports plain text and images.
/// - Deduplicates consecutive identical text copies (preserving pin state).
/// - Limits *unpinned* history to `settings.maxItems` entries; pinned items
///   are never auto-removed.
/// - Persists history to disk via `PersistenceManager` and restores it on
///   launch.
/// - Restarts the poll timer whenever `settings.pollInterval` changes.
final class ClipboardManager: ObservableObject {

    // MARK: - Published State

    /// Clipboard history in insertion order, newest entry first.
    @Published private(set) var items: [ClipboardItem] = []

    // MARK: - Dependencies

    let settings: ClipboardSettings

    // MARK: - Private State

    private var lastChangeCount: Int
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init / Deinit

    init(settings: ClipboardSettings) {
        self.settings       = settings
        lastChangeCount     = NSPasteboard.general.changeCount

        // Restore persisted history before starting the monitor.
        items = PersistenceManager.shared.load()

        startMonitoring()

        // Restart the poll timer whenever the interval preference changes.
        settings.$pollInterval
            .dropFirst()
            .sink { [weak self] _ in self?.restartMonitoring() }
            .store(in: &cancellables)

        // Persist history to disk whenever items change (debounced).
        $items
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { items in
                DispatchQueue.global(qos: .utility).async {
                    PersistenceManager.shared.save(items)
                }
            }
            .store(in: &cancellables)
    }

    deinit {
        stopMonitoring()
    }

    // MARK: - Monitoring

    func startMonitoring() {
        let interval = settings.pollInterval
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func restartMonitoring() {
        stopMonitoring()
        startMonitoring()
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
        if let images = pasteboard.readObjects(forClasses: [NSImage.self],
                                               options: nil) as? [NSImage],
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

            var newItem = item

            // Deduplicate text: if the same string already exists, bubble it
            // to the top while preserving its pin state.
            if item.contentType == .text, let text = item.text {
                if let existing = self.items.first(
                    where: { $0.contentType == .text && $0.text == text }
                ) {
                    newItem.isPinned = existing.isPinned
                }
                self.items.removeAll { $0.contentType == .text && $0.text == text }
            }

            self.items.insert(newItem, at: 0)

            // Trim: pinned items are never evicted; unpinned items are capped
            // at the configured limit.
            let limit = self.settings.maxItems
            var unpinnedSeen = 0
            self.items = self.items.filter { entry in
                if entry.isPinned { return true }
                unpinnedSeen += 1
                return unpinnedSeen <= limit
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

    /// Toggles the pinned state of `item`.
    func togglePin(_ item: ClipboardItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].isPinned.toggle()
    }
}
