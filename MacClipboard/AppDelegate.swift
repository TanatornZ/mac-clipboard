import AppKit
import Carbon
import SwiftUI

/// Manages the status-bar item, popover window, and global hotkey lifecycle.
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {

    // MARK: - Properties

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!

    private let settings = ClipboardSettings()
    private lazy var clipboardManager = ClipboardManager(settings: settings)

    /// Tracks click-outside events so the popover can be closed when the user
    /// clicks elsewhere on the screen.
    private var eventMonitor: Any?

    /// The frontmost app that was active *before* the popover was shown.
    /// After the user selects a clipboard item we re-activate it, letting the
    /// user paste immediately with ⌘V.
    private var previousApp: NSRunningApplication?

    // MARK: - NSApplicationDelegate

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusBar()
        setupHotkey()
    }

    func applicationWillTerminate(_ notification: Notification) {
        HotkeyManager.shared.unregister()
        // Flush any pending debounced save immediately on quit.
        clipboardManager.flushHistory()
    }

    // MARK: - Status Bar

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "doc.on.clipboard",
                accessibilityDescription: "Clipboard History"
            )
            button.action = #selector(handleStatusButtonClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
        }

        popover = NSPopover()
        popover.contentSize = ContentView.panelSize
        popover.behavior = .transient
        popover.delegate = self
        popover.contentViewController = NSHostingController(
            rootView: ContentView(
                clipboardManager: clipboardManager,
                settings: settings
            ) { [weak self] item in
                self?.didSelectItem(item)
            }
        )
    }

    @objc private func handleStatusButtonClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(
            NSMenuItem(
                title: "Quit MacClipboard",
                action: #selector(NSApplication.terminate(_:)),
                keyEquivalent: "q"
            )
        )
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        // Reset so left-click still uses the action target
        statusItem.menu = nil
    }

    // MARK: - Popover

    func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }

    func showPopover() {
        guard let button = statusItem.button else { return }
        previousApp = NSWorkspace.shared.frontmostApplication
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)

        // Monitor clicks outside the popover
        eventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            self?.closePopover()
        }
    }

    func closePopover() {
        popover.performClose(nil)
    }

    func popoverDidClose(_ notification: Notification) {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    // MARK: - Item Selection

    /// Called when the user taps a clipboard item row.
    private func didSelectItem(_ item: ClipboardItem) {
        clipboardManager.copyToClipboard(item)
        closePopover()
        // Restore focus to the previous application so the user can paste at once
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            self?.previousApp?.activate(options: [])
        }
    }

    // MARK: - Global Hotkey (⌘⇧V)

    private func setupHotkey() {
        // kVK_ANSI_V = 0x09, cmdKey | shiftKey = 0x100 | 0x200
        HotkeyManager.shared.register(
            keyCode: UInt32(kVK_ANSI_V),
            modifiers: UInt32(cmdKey | shiftKey)
        ) { [weak self] in
            DispatchQueue.main.async {
                self?.togglePopover()
            }
        }
    }
}
