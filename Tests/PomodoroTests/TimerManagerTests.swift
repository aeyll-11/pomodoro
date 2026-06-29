import Testing
import Foundation
@testable import Pomodoro

@Suite("TimerManager")
struct TimerManagerTests {
    func makeManager() -> TimerManager {
        let settings = SettingsManager(suiteName: "com.pomodoro.test.\(UUID().uuidString)")
        settings.selectedPreset = .classic
        settings.autoAdvance = false
        return TimerManager(settings: settings)
    }

    @Test func startsIdle() {
        let tm = makeManager()
        #expect(tm.phase == .idle)
        #expect(tm.isRunning == false)
        #expect(tm.remainingSeconds == 0)
    }

    @Test func startBeginsWorkPhase() {
        let tm = makeManager()
        tm.start()
        #expect(tm.phase == .work)
        #expect(tm.isRunning == true)
        #expect(tm.remainingSeconds == 1500)
        #expect(tm.totalSeconds == 1500)
    }

    @Test func pauseAndResume() {
        let tm = makeManager()
        tm.start()
        tm.pause()
        #expect(tm.isRunning == false)
        #expect(tm.phase == .work)
        tm.resume()
        #expect(tm.isRunning == true)
    }

    @Test func resetGoesToIdle() {
        let tm = makeManager()
        tm.start()
        tm.reset()
        #expect(tm.phase == .idle)
        #expect(tm.isRunning == false)
        #expect(tm.completedCycles == 0)
    }

    @Test func skipAdvancesPhase() {
        let tm = makeManager()
        tm.start()
        #expect(tm.phase == .work)
        tm.skip()
        #expect(tm.phase == .shortBreak)
        #expect(tm.remainingSeconds == 300)
    }

    @Test func progressCalculation() {
        let tm = makeManager()
        tm.start()
        #expect(tm.progress == 0.0)
    }

    @Test func phaseCycleOrder() {
        let tm = makeManager()
        tm.start()
        // Work -> Short Break -> Work -> Short Break -> Work -> Short Break -> Work -> Long Break
        #expect(tm.phase == .work)
        tm.skip() // -> short break
        #expect(tm.phase == .shortBreak)
        tm.skip() // -> work
        #expect(tm.phase == .work)
        tm.skip() // -> short break
        #expect(tm.phase == .shortBreak)
        tm.skip() // -> work
        #expect(tm.phase == .work)
        tm.skip() // -> short break
        #expect(tm.phase == .shortBreak)
        tm.skip() // -> work (4th cycle)
        #expect(tm.phase == .work)
        tm.skip() // -> long break (after 4th work)
        #expect(tm.phase == .longBreak)
    }

    @Test func completedCyclesIncrements() {
        let tm = makeManager()
        tm.start()
        tm.skip() // finish work 1 -> short break
        #expect(tm.completedCycles == 1)
        tm.skip() // finish short break -> work
        #expect(tm.completedCycles == 1) // breaks don't count
        tm.skip() // finish work 2 -> short break
        #expect(tm.completedCycles == 2)
    }
}
