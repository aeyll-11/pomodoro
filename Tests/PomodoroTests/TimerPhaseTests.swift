import Testing
@testable import Pomodoro

@Suite("TimerPhase")
struct TimerPhaseTests {
    @Test func labels() {
        #expect(TimerPhase.idle.label == "Idle")
        #expect(TimerPhase.work.label == "Work")
        #expect(TimerPhase.shortBreak.label == "Short Break")
        #expect(TimerPhase.longBreak.label == "Long Break")
    }

    @Test func isBreak() {
        #expect(!TimerPhase.idle.isBreak)
        #expect(!TimerPhase.work.isBreak)
        #expect(TimerPhase.shortBreak.isBreak)
        #expect(TimerPhase.longBreak.isBreak)
    }
}
