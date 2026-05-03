import SwiftUI

@main
struct MacClipboardApp: App {
    /// The AppDelegate manages the status-bar item, popover, and global hotkey.
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // A Settings scene is required as a placeholder so SwiftUI doesn't open
        // a default main window. The real UI lives in an NSPopover.
        Settings {
            EmptyView()
        }
    }
}
