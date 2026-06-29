import Foundation
import SwiftData

@Model
final class PomodoroSession {
    var startDate: Date
    var duration: Int
    var phaseRaw: String
    var completed: Bool
    var presetName: String

    var phase: TimerPhase {
        get { TimerPhase(rawValue: phaseRaw) ?? .work }
        set { phaseRaw = newValue.rawValue }
    }

    init(startDate: Date, duration: Int, phase: TimerPhase, completed: Bool, presetName: String) {
        self.startDate = startDate
        self.duration = duration
        self.phaseRaw = phase.rawValue
        self.completed = completed
        self.presetName = presetName
    }
}
