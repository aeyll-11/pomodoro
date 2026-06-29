import Testing
@testable import Pomodoro

@Suite("TimerPreset")
struct TimerPresetTests {
    @Test func classicDurations() {
        let p = TimerPreset.classic
        #expect(p.workDuration == 1500)
        #expect(p.shortBreakDuration == 300)
        #expect(p.longBreakDuration == 900)
        #expect(p.cyclesBeforeLongBreak == 4)
    }

    @Test func fiftyTenDurations() {
        let p = TimerPreset.fiftyTen
        #expect(p.workDuration == 3000)
        #expect(p.shortBreakDuration == 600)
        #expect(p.longBreakDuration == 1200)
        #expect(p.cyclesBeforeLongBreak == 4)
    }

    @Test func deepWorkDurations() {
        let p = TimerPreset.deepWork
        #expect(p.workDuration == 5400)
        #expect(p.shortBreakDuration == 1200)
        #expect(p.longBreakDuration == 1800)
        #expect(p.cyclesBeforeLongBreak == 2)
    }

    @Test func allPresetsCount() {
        #expect(TimerPreset.allPresets.count == 3)
    }

    @Test func identifiable() {
        #expect(TimerPreset.classic.id == "Classic")
    }
}
