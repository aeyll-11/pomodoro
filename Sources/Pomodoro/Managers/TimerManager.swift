import Foundation
import Combine

@Observable
final class TimerManager {
    private let settings: SettingsManager
    private var timer: AnyCancellable?
    private var endDate: Date?

    private(set) var phase: TimerPhase = .idle
    private(set) var remainingSeconds: Int = 0
    private(set) var totalSeconds: Int = 0
    private(set) var isRunning: Bool = false
    private(set) var completedCycles: Int = 0

    private var workCycleIndex: Int = 0

    var onPhaseComplete: ((TimerPhase) -> Void)?

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return Double(totalSeconds - remainingSeconds) / Double(totalSeconds)
    }

    init(settings: SettingsManager) {
        self.settings = settings
    }

    func start() {
        completedCycles = 0
        workCycleIndex = 0
        beginPhase(.work)
    }

    func pause() {
        timer?.cancel()
        timer = nil
        if let endDate {
            remainingSeconds = max(0, Int(endDate.timeIntervalSinceNow.rounded(.up)))
        }
        endDate = nil
        isRunning = false
    }

    func resume() {
        guard phase != .idle, !isRunning else { return }
        endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        startTicking()
        isRunning = true
    }

    func reset() {
        timer?.cancel()
        timer = nil
        endDate = nil
        phase = .idle
        remainingSeconds = 0
        totalSeconds = 0
        isRunning = false
        completedCycles = 0
        workCycleIndex = 0
    }

    func skip() {
        let completedPhase = phase
        if completedPhase == .work {
            completedCycles += 1
            workCycleIndex += 1
        }
        onPhaseComplete?(completedPhase)
        let next = nextPhase(after: completedPhase)
        beginPhase(next)
    }

    private func beginPhase(_ newPhase: TimerPhase) {
        timer?.cancel()
        phase = newPhase
        let duration = duration(for: newPhase)
        totalSeconds = duration
        remainingSeconds = duration
        endDate = Date().addingTimeInterval(TimeInterval(duration))
        startTicking()
        isRunning = true
    }

    private func startTicking() {
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }

    private func tick() {
        guard let endDate else { return }
        let remaining = Int(endDate.timeIntervalSinceNow.rounded(.up))
        if remaining <= 0 {
            remainingSeconds = 0
            let completedPhase = phase
            if completedPhase == .work {
                completedCycles += 1
                workCycleIndex += 1
            }
            onPhaseComplete?(completedPhase)

            if settings.autoAdvance {
                let next = nextPhase(after: completedPhase)
                beginPhase(next)
            } else {
                timer?.cancel()
                timer = nil
                self.endDate = nil
                isRunning = false
            }
        } else {
            remainingSeconds = remaining
        }
    }

    private func nextPhase(after current: TimerPhase) -> TimerPhase {
        let preset = settings.activePreset
        switch current {
        case .idle:
            return .work
        case .work:
            if workCycleIndex >= preset.cyclesBeforeLongBreak {
                workCycleIndex = 0
                return .longBreak
            }
            return .shortBreak
        case .shortBreak:
            return .work
        case .longBreak:
            return .work
        }
    }

    private func duration(for phase: TimerPhase) -> Int {
        let preset = settings.activePreset
        switch phase {
        case .idle: return 0
        case .work: return preset.workDuration
        case .shortBreak: return preset.shortBreakDuration
        case .longBreak: return preset.longBreakDuration
        }
    }
}
