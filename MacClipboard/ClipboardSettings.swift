import Foundation
import Combine

/// Persists user-configurable preferences in `UserDefaults`.
///
/// Both properties are `@Published` so observers (including `ClipboardManager`)
/// can react to changes without polling.
final class ClipboardSettings: ObservableObject {

    // MARK: - Defaults

    static let defaultMaxItems    = 50
    static let defaultPollInterval = 0.5
    private let defaults: UserDefaults

    // MARK: - Published Properties

    /// Maximum number of *unpinned* items kept in history (10 – 500).
    @Published var maxItems: Int {
        didSet { defaults.set(maxItems, forKey: Keys.maxItems) }
    }

    /// How often (in seconds) the pasteboard is polled for new content (0.25 – 5.0).
    @Published var pollInterval: Double {
        didSet { defaults.set(pollInterval, forKey: Keys.pollInterval) }
    }

    // MARK: - Private

    private enum Keys {
        static let maxItems     = "maxItems"
        static let pollInterval = "pollInterval"
    }

    // MARK: - Init

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let storedMax = defaults.integer(forKey: Keys.maxItems)
        maxItems = (10...500).contains(storedMax) ? storedMax : Self.defaultMaxItems

        let storedInterval = defaults.double(forKey: Keys.pollInterval)
        pollInterval = (0.25...5.0).contains(storedInterval) ? storedInterval : Self.defaultPollInterval
    }

    func restoreDefaults() {
        maxItems = Self.defaultMaxItems
        pollInterval = Self.defaultPollInterval
    }
}
