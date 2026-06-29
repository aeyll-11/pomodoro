import SwiftUI
import SwiftData

@main
struct PomodoroApp: App {
    @State private var timerManager: TimerManager
    @State private var settingsManager: SettingsManager
    @State private var notificationManager: NotificationManager
    @State private var showWidget = false
    // panelController will be wired in Task 6 (FloatingPanelController)

    init() {
        let settings = SettingsManager()
        let timer = TimerManager(settings: settings)
        let notifications = NotificationManager(settings: settings)

        timer.onPhaseComplete = { [weak notifications] phase in
            guard let notifications else { return }
            let nextPhase: TimerPhase = phase == .work ? .shortBreak : .work
            notifications.sendPhaseComplete(phase: phase, nextPhase: nextPhase)
        }

        notifications.requestPermission()

        _timerManager = State(initialValue: timer)
        _settingsManager = State(initialValue: settings)
        _notificationManager = State(initialValue: notifications)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                timer: timerManager,
                settings: settingsManager,
                showWidget: $showWidget
            )
            .modelContainer(for: PomodoroSession.self)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "circle.fill")
                    .foregroundStyle(timerManager.phase.color)
                    .font(.system(size: 9))
                if timerManager.phase != .idle {
                    Text(TimeFormatting.format(seconds: timerManager.remainingSeconds))
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
