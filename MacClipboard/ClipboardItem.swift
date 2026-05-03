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

    // MARK: Initializers

    init(text: String) {
        self.id = UUID()
        self.contentType = .text
        self.text = text
        self.image = nil
        self.timestamp = Date()
    }

    init(image: NSImage) {
        self.id = UUID()
        self.contentType = .image
        self.text = nil
        self.image = image
        self.timestamp = Date()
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
}
