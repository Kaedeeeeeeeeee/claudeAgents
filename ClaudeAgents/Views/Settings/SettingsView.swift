import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Section("Claude CLI") {
                TextField("Claude Path", text: $settings.claudePath)
                    .textFieldStyle(.roundedBorder)

                Picker("Default Model", selection: $settings.defaultModel) {
                    ForEach(AppSettings.availableModels, id: \.self) { model in
                        Text(model.capitalized).tag(model)
                    }
                }

                Picker("Permission Mode", selection: $settings.permissionMode) {
                    ForEach(AppSettings.PermissionMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
            }

            Section("Display") {
                Toggle("Show Cost Badges", isOn: $settings.showCostBadges)

                Stepper("Terminal Font Size: \(settings.terminalFontSize)", value: $settings.terminalFontSize, in: 9...24)
                Stepper("Editor Font Size: \(settings.editorFontSize)", value: $settings.editorFontSize, in: 9...24)
            }
        }
        .formStyle(.grouped)
        .frame(width: 450, height: 300)
        .navigationTitle("Settings")
    }
}
