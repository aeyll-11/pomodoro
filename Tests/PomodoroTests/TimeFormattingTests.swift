import Testing
@testable import Pomodoro

@Suite("TimeFormatting")
struct TimeFormattingTests {
    @Test func zero() {
        #expect(TimeFormatting.format(seconds: 0) == "00:00")
    }

    @Test func underOneMinute() {
        #expect(TimeFormatting.format(seconds: 45) == "00:45")
    }

    @Test func exactMinutes() {
        #expect(TimeFormatting.format(seconds: 300) == "05:00")
    }

    @Test func mixedMinutesSeconds() {
        #expect(TimeFormatting.format(seconds: 1500) == "25:00")
        #expect(TimeFormatting.format(seconds: 1499) == "24:59")
    }

    @Test func overOneHour() {
        #expect(TimeFormatting.format(seconds: 5400) == "90:00")
    }
}
