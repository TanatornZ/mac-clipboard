import Foundation
import AppKit

/// Saves and restores clipboard history to/from the user's Application Support
/// directory so history survives app restarts.
///
/// **Layout on disk:**
/// ```
/// ~/Library/Application Support/MacClipboard/
/// ├── history.json          – JSON array of PersistedItem records
/// └── Images/
///     ├── <uuid>.png        – one PNG per captured image
///     └── …
/// ```
final class PersistenceManager {

    // MARK: - Singleton

    static let shared = PersistenceManager()

    // MARK: - Paths

    private let appSupportURL: URL
    private let catalogURL: URL
    private let imagesDir: URL

    // MARK: - Init

    private init() {
        guard let base = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("MacClipboard", isDirectory: true)
        else {
            // Extremely unlikely; fall back to a temp dir so the app still works.
            let fallback = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("MacClipboard", isDirectory: true)
            appSupportURL = fallback
            catalogURL    = fallback.appendingPathComponent("history.json")
            imagesDir     = fallback.appendingPathComponent("Images", isDirectory: true)
            try? FileManager.default.createDirectory(at: imagesDir,
                                                     withIntermediateDirectories: true)
            return
        }
        appSupportURL = base
        catalogURL    = base.appendingPathComponent("history.json")
        imagesDir     = base.appendingPathComponent("Images", isDirectory: true)

        try? FileManager.default.createDirectory(at: appSupportURL,
                                                 withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: imagesDir,
                                                 withIntermediateDirectories: true)
    }

    // MARK: - Save

    /// Serialises `items` to disk.  Image data is written as individual PNG
    /// files; orphaned image files (no longer referenced by any item) are
    /// deleted automatically.
    func save(_ items: [ClipboardItem]) {
        var persisted: [ClipboardItem.PersistedItem] = []
        var referencedImageFiles = Set<String>()

        for item in items {
            switch item.contentType {
            case .text:
                persisted.append(
                    ClipboardItem.PersistedItem(
                        id: item.id,
                        contentType: "text",
                        text: item.text,
                        imageFileName: nil,
                        timestamp: item.timestamp,
                        isPinned: item.isPinned
                    )
                )
            case .image:
                guard let image = item.image else { continue }
                let fileName = "\(item.id.uuidString).png"
                let fileURL  = imagesDir.appendingPathComponent(fileName)
                if !FileManager.default.fileExists(atPath: fileURL.path) {
                    writeImage(image, to: fileURL)
                }
                referencedImageFiles.insert(fileName)
                persisted.append(
                    ClipboardItem.PersistedItem(
                        id: item.id,
                        contentType: "image",
                        text: nil,
                        imageFileName: fileName,
                        timestamp: item.timestamp,
                        isPinned: item.isPinned
                    )
                )
            }
        }

        pruneOrphanImages(keeping: referencedImageFiles)

        if let data = try? JSONEncoder().encode(persisted) {
            try? data.write(to: catalogURL, options: .atomic)
        }
    }

    // MARK: - Load

    /// Reads the persisted catalog from disk and returns the reconstructed items.
    /// Returns an empty array if no catalog exists or the file is unreadable.
    func load() -> [ClipboardItem] {
        guard
            let data      = try? Data(contentsOf: catalogURL),
            let persisted = try? JSONDecoder().decode([ClipboardItem.PersistedItem].self,
                                                     from: data)
        else { return [] }

        return persisted.compactMap { p -> ClipboardItem? in
            switch p.contentType {
            case "text":
                guard let text = p.text else { return nil }
                return ClipboardItem(id: p.id,
                                     text: text,
                                     timestamp: p.timestamp,
                                     isPinned: p.isPinned)
            case "image":
                guard
                    let fileName = p.imageFileName,
                    let image    = NSImage(contentsOf: imagesDir.appendingPathComponent(fileName))
                else { return nil }
                return ClipboardItem(id: p.id,
                                     image: image,
                                     timestamp: p.timestamp,
                                     isPinned: p.isPinned)
            default:
                return nil
            }
        }
    }

    // MARK: - Helpers

    private func writeImage(_ image: NSImage, to url: URL) {
        guard
            let tiff   = image.tiffRepresentation,
            let bitmap = NSBitmapImageRep(data: tiff),
            let png    = bitmap.representation(using: .png, properties: [:])
        else { return }
        try? png.write(to: url, options: .atomic)
    }

    private func pruneOrphanImages(keeping referenced: Set<String>) {
        guard let files = try? FileManager.default.contentsOfDirectory(
            atPath: imagesDir.path
        ) else { return }
        for file in files where !referenced.contains(file) {
            try? FileManager.default.removeItem(
                at: imagesDir.appendingPathComponent(file)
            )
        }
    }
}
