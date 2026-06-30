import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers

struct SettingsView: View {
    @Bindable var settings: SettingsManager

    var body: some View {
        Form {
            Section("Timer") {
                Picker("Preset", selection: $settings.selectedPreset) {
                    ForEach(TimerPreset.allPresets) { preset in
                        Text(preset.name).tag(preset)
                    }
                    Text("Custom").tag(settings.customPreset)
                }
                .pickerStyle(.segmented)

                if settings.selectedPreset == settings.customPreset {
                    LabeledContent("Work") {
                        Stepper(
                            "\(settings.customPreset.workDuration / 60) min",
                            value: Binding(
                                get: { settings.customPreset.workDuration / 60 },
                                set: { settings.customPreset.workDuration = $0 * 60 }
                            ),
                            in: 1...120
                        )
                    }
                    LabeledContent("Short Break") {
                        Stepper(
                            "\(settings.customPreset.shortBreakDuration / 60) min",
                            value: Binding(
                                get: { settings.customPreset.shortBreakDuration / 60 },
                                set: { settings.customPreset.shortBreakDuration = $0 * 60 }
                            ),
                            in: 1...60
                        )
                    }
                    LabeledContent("Long Break") {
                        Stepper(
                            "\(settings.customPreset.longBreakDuration / 60) min",
                            value: Binding(
                                get: { settings.customPreset.longBreakDuration / 60 },
                                set: { settings.customPreset.longBreakDuration = $0 * 60 }
                            ),
                            in: 1...60
                        )
                    }
                    LabeledContent("Cycles before long break") {
                        Stepper(
                            "\(settings.customPreset.cyclesBeforeLongBreak)",
                            value: Binding(
                                get: { settings.customPreset.cyclesBeforeLongBreak },
                                set: { settings.customPreset.cyclesBeforeLongBreak = $0 }
                            ),
                            in: 1...10
                        )
                    }
                }
            }

            Section("Notifications") {
                Toggle("System Notifications", isOn: $settings.notificationEnabled)
                Toggle("Sound", isOn: $settings.soundEnabled)
                Toggle("Visual Flash", isOn: $settings.flashEnabled)
            }

            Section("Widget Image") {
                HStack {
                    if let path = settings.widgetImagePath {
                        Text(URL(fileURLWithPath: path).lastPathComponent)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Button("Remove") {
                            settings.widgetImagePath = nil
                        }
                        .foregroundStyle(.red)
                    } else {
                        Text("No image selected")
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    Button("Choose...") {
                        let panel = NSOpenPanel()
                        panel.allowedContentTypes = [.png, .gif, .jpeg]
                        panel.allowsMultipleSelection = false
                        panel.canChooseDirectories = false
                        if panel.runModal() == .OK, let url = panel.url {
                            settings.widgetImagePath = url.path
                        }
                    }
                }
            }

            Section("Behavior") {
                Toggle("Auto-advance to next phase", isOn: $settings.autoAdvance)
                if Bundle.main.bundleIdentifier != nil {
                    Toggle("Launch at Login", isOn: Binding(
                        get: { SMAppService.mainApp.status == .enabled },
                        set: { enabled in
                            try? enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                        }
                    ))
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 360)
        .padding()
    }
}

enum SettingsWindow {
    private static var window: NSWindow?

    static func show(settings: SettingsManager) {
        if let window, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let hostingView = NSHostingView(rootView: SettingsView(settings: settings))
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 400),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentView = hostingView
        window.title = "Pomodoro Settings"
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }
}
