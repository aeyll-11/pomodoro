import Foundation

struct TimerPreset: Codable, Equatable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    var workDuration: Int           // seconds
    var shortBreakDuration: Int     // seconds
    var longBreakDuration: Int      // seconds
    var cyclesBeforeLongBreak: Int

    static let classic = TimerPreset(
        name: "Classic",
        workDuration: 25 * 60,
        shortBreakDuration: 5 * 60,
        longBreakDuration: 15 * 60,
        cyclesBeforeLongBreak: 4
    )

    static let fiftyTen = TimerPreset(
        name: "50/10",
        workDuration: 50 * 60,
        shortBreakDuration: 10 * 60,
        longBreakDuration: 20 * 60,
        cyclesBeforeLongBreak: 4
    )

    static let deepWork = TimerPreset(
        name: "Deep Work",
        workDuration: 90 * 60,
        shortBreakDuration: 20 * 60,
        longBreakDuration: 30 * 60,
        cyclesBeforeLongBreak: 2
    )

    static let allPresets: [TimerPreset] = [.classic, .fiftyTen, .deepWork]
}
