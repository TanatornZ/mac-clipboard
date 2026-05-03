import Foundation
import AppKit

// MARK: - Content Type

/// The kind of content stored inside a `ClipboardItem`.
enum ClipboardContentType: Equatable {
    case text
    case image
}

// MARK: - Model

/// A single entry in the clipboard history.
struct ClipboardItem: Identifiable {
    let id: UUID
    let contentType: ClipboardContentType

    /// Non-nil when `contentType == .text`.
    let text: String?

    /// Non-nil when `contentType == .image`.
    let image: NSImage?

    let timestamp: Date

    /// When `true` the item is anchored to the top of the list and is never
    /// removed by the automatic history-size trim.
    var isPinned: Bool

    // MARK: Initializers

    /// Creates a new text item captured from the clipboard right now.
    init(text: String, isPinned: Bool = false) {
        self.id          = UUID()
        self.contentType = .text
        self.text        = text
        self.image       = nil
        self.timestamp   = Date()
        self.isPinned    = isPinned
    }

    /// Creates a new image item captured from the clipboard right now.
    init(image: NSImage, isPinned: Bool = false) {
        self.id          = UUID()
        self.contentType = .image
        self.text        = nil
        self.image       = image
        self.timestamp   = Date()
        self.isPinned    = isPinned
    }

    /// Restores a text item loaded from persistent storage.
    init(id: UUID, text: String, timestamp: Date, isPinned: Bool) {
        self.id          = id
        self.contentType = .text
        self.text        = text
        self.image       = nil
        self.timestamp   = timestamp
        self.isPinned    = isPinned
    }

    /// Restores an image item loaded from persistent storage.
    init(id: UUID, image: NSImage, timestamp: Date, isPinned: Bool) {
        self.id          = id
        self.contentType = .image
        self.text        = nil
        self.image       = image
        self.timestamp   = timestamp
        self.isPinned    = isPinned
    }

    // MARK: Display Helpers

    /// A human-readable summary used in the list and for search filtering.
    var displayText: String {
        switch contentType {
        case .text:
            return text ?? ""
        case .image:
            let w = Int(image?.size.width ?? 0)
            let h = Int(image?.size.height ?? 0)
            return "Image \(w) × \(h) px"
        }
    }

    // MARK: - Persistence DTO

    /// Lightweight `Codable` representation stored in `history.json`.
    /// `NSImage` is not `Codable`, so images are referenced by filename only.
    struct PersistedItem: Codable {
        let id: UUID
        let contentType: String
        let text: String?
        let imageFileName: String?
        let timestamp: Date
        let isPinned: Bool
    }
}
