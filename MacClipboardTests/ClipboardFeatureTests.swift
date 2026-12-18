import AppKit
import Carbon
import SwiftUI
import XCTest

final class ClipboardFeatureTests: XCTestCase {
    private var directory: URL!
    private var defaultsName: String!
    private var defaults: UserDefaults!
    private var pasteboard: NSPasteboard!
    private var settings: ClipboardSettings!
    private var persistence: PersistenceManager!
    private var manager: ClipboardManager!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defaultsName = "MacClipboard.tests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: defaultsName))
        pasteboard = .withUniqueName()
        settings = ClipboardSettings(defaults: defaults)
        settings.pollInterval = 0.25
        persistence = PersistenceManager(directory: directory)
        manager = ClipboardManager(settings: settings, pasteboard: pasteboard, persistence: persistence)
    }

    override func tearDownWithError() throws {
        manager?.flushHistory()
        manager = nil
        pasteboard?.releaseGlobally()
        if let defaultsName = defaultsName {
            defaults?.removePersistentDomain(forName: defaultsName)
        }
        if let directory = directory, FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.removeItem(at: directory)
        }
    }

    func testTextCaptureSearchPinningAndCopy() throws {
        let favorite = try capture("Design Notes")
        _ = try capture("Next meeting")
        manager.togglePin(favorite)

        XCTAssertEqual(manager.history(matching: "").map(\.text), ["Design Notes", "Next meeting"])
        XCTAssertEqual(manager.history(matching: "dEsIgN").first?.id, favorite.id)
        XCTAssertTrue(manager.history(matching: "missing").isEmpty)

        let repeated = try capture("Design Notes")
        XCTAssertTrue(repeated.isPinned)
        XCTAssertEqual(manager.items.count, 2)
        XCTAssertEqual(manager.items.filter { $0.text == repeated.text }.count, 1)

        manager.copyToClipboard(repeated)
        XCTAssertEqual(pasteboard.string(forType: .string), repeated.text)
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        XCTAssertEqual(manager.items.first?.id, repeated.id)

        manager.togglePin(repeated)
        XCTAssertFalse(try XCTUnwrap(manager.items.first).isPinned)
    }

    func testHistoryLimitDoesNotEvictPinsAndClearIgnoresFilter() throws {
        settings.maxItems = 10
        let pinned = try capture("Keep this")
        manager.togglePin(pinned)
        for index in 0...10 {
            _ = try capture("Recent \(index)")
        }

        XCTAssertEqual(manager.items.count, 11)
        XCTAssertEqual(manager.history(matching: "").first?.id, pinned.id)
        XCTAssertFalse(manager.items.contains { $0.text == "Recent 0" })

        let recent = try XCTUnwrap(manager.history(matching: "Recent 3").first)
        manager.remove(recent)
        XCTAssertFalse(manager.items.contains { $0.id == recent.id })
        manager.remove(pinned)
        XCTAssertFalse(manager.items.contains { $0.id == pinned.id })

        _ = try capture("Keep this again")
        XCTAssertEqual(manager.history(matching: "keep").count, 1)
        manager.clearAll()
        XCTAssertTrue(manager.items.isEmpty)
    }

    func testImageCopyAndHistoryRestore() throws {
        let text = try capture("Retain after restart")
        manager.togglePin(text)
        let image = NSImage(size: NSSize(width: 12, height: 8), flipped: false) { rect in
            NSColor.systemIndigo.setFill()
            rect.fill()
            return true
        }
        pasteboard.clearContents()
        XCTAssertTrue(pasteboard.writeObjects([image]))
        waitUntil("Image is captured") { self.manager.items.first?.contentType == .image }
        let clip = try XCTUnwrap(manager.items.first)
        XCTAssertEqual(clip.image?.size, image.size)
        XCTAssertEqual(manager.history(matching: "iMaGe").first?.id, clip.id)

        manager.copyToClipboard(clip)
        let images = pasteboard.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage]
        XCTAssertEqual(images?.first?.size, image.size)
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        XCTAssertEqual(manager.items.first?.id, clip.id)

        manager.flushHistory()
        manager = nil
        manager = ClipboardManager(settings: settings, pasteboard: pasteboard, persistence: persistence)
        XCTAssertEqual(manager.items.map(\.id), [clip.id, text.id])
        XCTAssertEqual(manager.items[0].image?.size, image.size)
        XCTAssertTrue(manager.items[1].isPinned)

        manager.remove(clip)
        manager.flushHistory()
        let imagesDirectory = directory.appendingPathComponent("Images", isDirectory: true)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: imagesDirectory.path).isEmpty)
    }

    func testPreferencesPersistAndNewPollIntervalTakesEffect() throws {
        settings.maxItems = 120
        settings.pollInterval = 5
        let restored = ClipboardSettings(defaults: defaults)
        XCTAssertEqual(restored.maxItems, 120)
        XCTAssertEqual(restored.pollInterval, 5)

        settings.pollInterval = 0.25
        _ = try capture("Captured with the updated timer")

        settings.restoreDefaults()
        let reset = ClipboardSettings(defaults: defaults)
        XCTAssertEqual(reset.maxItems, 50)
        XCTAssertEqual(reset.pollInterval, 0.5)
    }

    func testExistingCatalogLoadsAndClearAllPersists() throws {
        manager.flushHistory()
        manager = nil
        let oldClip = ClipboardItem.PersistedItem(
            id: UUID(), contentType: "text", text: "Existing history",
            imageFileName: nil, timestamp: Date(), isPinned: true
        )
        let data = try JSONEncoder().encode([oldClip])
        try data.write(to: directory.appendingPathComponent("history.json"), options: .atomic)
        manager = ClipboardManager(settings: settings, pasteboard: pasteboard, persistence: persistence)

        XCTAssertEqual(manager.items.first?.id, oldClip.id)
        XCTAssertEqual(manager.items.first?.text, oldClip.text)
        XCTAssertEqual(manager.items.first?.isPinned, true)
        manager.clearAll()
        manager.flushHistory()
        XCTAssertTrue(persistence.load().isEmpty)
    }

    func testKeyboardSelectionClampsAndConsumesOnlyHistoryKeys() throws {
        let clips = [ClipboardItem(text: "First"), ClipboardItem(text: "Last")]
        var selected: UUID?
        var copied: [UUID] = []
        let handler = KeyboardHandlerView(
            selectedItemID: Binding(get: { selected }, set: { selected = $0 }),
            items: clips,
            isEnabled: true,
            onConfirm: { copied.append($0.id) }
        )
        let down = try key(kVK_DownArrow)
        let up = try key(kVK_UpArrow)
        let enter = try key(kVK_Return)
        XCTAssertNil(handler.handle(down))
        XCTAssertEqual(selected, clips[0].id)
        XCTAssertNil(handler.handle(down))
        XCTAssertNil(handler.handle(down))
        XCTAssertEqual(selected, clips[1].id)
        XCTAssertNil(handler.handle(enter))
        XCTAssertEqual(copied, [clips[1].id])
        XCTAssertNil(handler.handle(up))
        XCTAssertNil(handler.handle(up))
        XCTAssertEqual(selected, clips[0].id)

        selected = nil
        XCTAssertNil(handler.handle(up))
        XCTAssertEqual(selected, clips[1].id)
        selected = nil
        XCTAssertNil(handler.handle(enter))
        XCTAssertEqual(copied, [clips[1].id, clips[0].id])

        let modified = try key(kVK_DownArrow, modifiers: .command)
        let tab = try key(kVK_Tab)
        XCTAssertTrue(handler.handle(modified) === modified)
        XCTAssertTrue(handler.handle(tab) === tab)

        let inactive = KeyboardHandlerView(selectedItemID: .constant(nil), items: clips, isEnabled: false) { _ in
            XCTFail("Disabled history handled Return")
        }
        let empty = KeyboardHandlerView(selectedItemID: .constant(nil), items: [], isEnabled: true) { _ in
            XCTFail("Empty history handled Return")
        }
        XCTAssertTrue(inactive.handle(enter) === enter)
        XCTAssertTrue(empty.handle(enter) === enter)
    }

    private func capture(_ text: String) throws -> ClipboardItem {
        let previousID = manager.items.first?.id
        pasteboard.clearContents()
        XCTAssertTrue(pasteboard.setString(text, forType: .string))
        waitUntil("Text is captured") {
            self.manager.items.first?.text == text && self.manager.items.first?.id != previousID
        }
        return try XCTUnwrap(manager.items.first)
    }

    private func waitUntil(_ description: String, condition: () -> Bool) {
        let deadline = Date().addingTimeInterval(1.5)
        while !condition(), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.02))
        }
        XCTAssertTrue(condition(), description)
    }

    private func key(_ keyCode: Int, modifiers: NSEvent.ModifierFlags = []) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: modifiers,
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            characters: "",
            charactersIgnoringModifiers: "",
            isARepeat: false,
            keyCode: UInt16(keyCode)
        ))
    }
}
