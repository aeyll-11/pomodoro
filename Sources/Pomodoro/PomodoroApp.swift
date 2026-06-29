import SwiftUI
import SwiftData

@main
struct PomodoroApp: App {
    @State private var timerManager: TimerManager
    @State private var settingsManager: SettingsManager
    @State private var notificationManager: NotificationManager
    @State private var sessionRecorder: SessionRecorder?
    @State private var showWidget = false
    @State private var panelController: FloatingPanelController?

    init() {
        let settings = SettingsManager()
        let timer = TimerManager(settings: settings)
        let notifications = NotificationManager(settings: settings)

        notifications.requestPermission()

        _timerManager = State(initialValue: timer)
        _settingsManager = State(initialValue: settings)
        _notificationManager = State(initialValue: notifications)
        _sessionRecorder = State(initialValue: SessionRecorder(
            timerManager: timer,
            notificationManager: notifications,
            settings: settings
        ))
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                timer: timerManager,
                settings: settingsManager,
                showWidget: $showWidget
            )
            .modelContainer(for: PomodoroSession.self)
            .onChange(of: showWidget) { _, visible in
                if visible {
                    if panelController == nil {
                        panelController = FloatingPanelController()
                    }
                    panelController?.show(timerManager: timerManager, settings: settingsManager)
                } else {
                    panelController?.close()
                }
            }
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

@Observable
final class SessionRecorder {
    private var modelContainer: ModelContainer?

    init(timerManager: TimerManager, notificationManager: NotificationManager, settings: SettingsManager) {
        let container = try? ModelContainer(for: PomodoroSession.self)
        self.modelContainer = container

        timerManager.onPhaseComplete = { phase in
            let nextPhase: TimerPhase = phase.isBreak ? .work : .shortBreak
            notificationManager.sendPhaseComplete(phase: phase, nextPhase: nextPhase)

            if phase == .work {
                Task { @MainActor in
                    guard let context = container?.mainContext else { return }
                    let session = PomodoroSession(
                        startDate: Date(),
                        duration: settings.activePreset.workDuration,
                        phase: .work,
                        completed: true,
                        presetName: settings.activePreset.name
                    )
                    context.insert(session)
                    try? context.save()
                }
            }
        }
    }
}
