import SwiftUI

@main
struct ClaudeAgentsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    private let cliService: ClaudeCLIService
    private let persistence: PersistenceService
    private let gitService: GitService
    private let settings: AppSettings

    init() {
        cliService = ClaudeCLIService()
        persistence = PersistenceService()
        gitService = GitService()
        settings = AppSettings()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(
                cliService: cliService,
                persistence: persistence,
                gitService: gitService,
                settings: settings
            )
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1200, height: 800)

        Settings {
            SettingsView(settings: settings)
        }
    }
}
