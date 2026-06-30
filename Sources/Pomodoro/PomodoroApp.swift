import SwiftUI
import SwiftData

@main
struct PomodoroApp: App {
    @State private var timerManager: TimerManager
    @State private var settingsManager: SettingsManager
    @State private var notificationManager: NotificationManager
    @State private var sessionRecorder: SessionRecorder?
    @State private var taskManager: TaskManager
    @State private var showWidget = false
    @State private var panelController: FloatingPanelController?

    private let modelContainer: ModelContainer

    init() {
        let settings = SettingsManager()
        let timer = TimerManager(settings: settings)
        let notifications = NotificationManager(settings: settings)
        let container = Self.makeContainer()

        notifications.requestPermission()

        _timerManager = State(initialValue: timer)
        _settingsManager = State(initialValue: settings)
        _notificationManager = State(initialValue: notifications)
        _taskManager = State(initialValue: TaskManager(container: container))
        _sessionRecorder = State(initialValue: SessionRecorder(
            container: container,
            timerManager: timer,
            notificationManager: notifications,
            settings: settings
        ))
        self.modelContainer = container
    }

    private static func makeContainer() -> ModelContainer {
        if let container = try? ModelContainer(for: PomodoroSession.self, TaskItem.self) {
            return container
        }
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try! ModelContainer(for: PomodoroSession.self, TaskItem.self, configurations: config)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                timer: timerManager,
                settings: settingsManager,
                tasks: taskManager,
                showWidget: $showWidget
            )
            .modelContainer(modelContainer)
            .onChange(of: showWidget) { _, visible in
                if visible {
                    if panelController == nil {
                        panelController = FloatingPanelController()
                    }
                    panelController?.show(
                        timerManager: timerManager,
                        settings: settingsManager,
                        tasks: taskManager
                    )
                } else {
                    panelController?.close()
                }
            }
        } label: {
            if timerManager.phase == .idle {
                Image(nsImage: Self.menuBarIcon)
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "circle.fill")
                        .foregroundStyle(timerManager.phase.color)
                        .font(.system(size: 9))
                    Text(TimeFormatting.format(seconds: timerManager.remainingSeconds))
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }

    private static let menuBarIcon: NSImage = {
        let fallback = NSImage(systemSymbolName: "timer", accessibilityDescription: "Pomodoro")!
        guard let url = Bundle.main.url(forResource: "icon", withExtension: "png"),
              let image = NSImage(contentsOf: url) else {
            return fallback
        }
        image.size = NSSize(width: 22, height: 22)
        return image
    }()
}

@Observable
final class SessionRecorder {
    private var modelContainer: ModelContainer

    init(container: ModelContainer, timerManager: TimerManager, notificationManager: NotificationManager, settings: SettingsManager) {
        self.modelContainer = container

        timerManager.onPhaseComplete = { phase in
            let nextPhase: TimerPhase = phase.isBreak ? .work : .shortBreak
            notificationManager.sendPhaseComplete(phase: phase, nextPhase: nextPhase)

            if phase == .work {
                Task { @MainActor in
                    let context = container.mainContext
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
