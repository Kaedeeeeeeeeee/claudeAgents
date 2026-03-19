import SwiftUI

// Keyboard shortcut constants used across the app
enum AppShortcuts {
    static let send = KeyboardShortcut(.return, modifiers: .command)
    static let newThread = KeyboardShortcut("n", modifiers: .command)
    static let toggleTerminal = KeyboardShortcut("j", modifiers: .command)
    static let toggleGit = KeyboardShortcut("g", modifiers: [.command, .shift])
    static let focusInput = KeyboardShortcut("l", modifiers: .command)
}
