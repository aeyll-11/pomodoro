import Foundation
import Testing
@testable import Pomodoro

@Suite("SettingsManager")
struct SettingsManagerTests {
    func makeSuite() -> String {
        "com.pomodoro.test.\(UUID().uuidString)"
    }

    @Test func defaultPresetIsClassic() {
        let sm = SettingsManager(suiteName: makeSuite())
        #expect(sm.selectedPreset == .classic)
    }

    @Test func persistsSelectedPreset() {
        let suite = makeSuite()
        let sm1 = SettingsManager(suiteName: suite)
        sm1.selectedPreset = .deepWork
        let sm2 = SettingsManager(suiteName: suite)
        #expect(sm2.selectedPreset == .deepWork)
    }

    @Test func activePresetReturnsSelectedForBuiltins() {
        let sm = SettingsManager(suiteName: makeSuite())
        sm.selectedPreset = .fiftyTen
        #expect(sm.activePreset == .fiftyTen)
    }

    @Test func defaultToggles() {
        let sm = SettingsManager(suiteName: makeSuite())
        #expect(sm.autoAdvance == true)
        #expect(sm.soundEnabled == true)
        #expect(sm.notificationEnabled == true)
        #expect(sm.flashEnabled == true)
    }

    @Test func persistsAutoAdvance() {
        let suite = makeSuite()
        let sm1 = SettingsManager(suiteName: suite)
        sm1.autoAdvance = false
        let sm2 = SettingsManager(suiteName: suite)
        #expect(sm2.autoAdvance == false)
    }
}
