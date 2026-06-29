import SwiftUI

enum TimerPhase: String, Codable, CaseIterable {
    case idle
    case work
    case shortBreak
    case longBreak

    var label: String {
        switch self {
        case .idle: "Idle"
        case .work: "Work"
        case .shortBreak: "Short Break"
        case .longBreak: "Long Break"
        }
    }

    var color: Color {
        switch self {
        case .idle: .gray
        case .work: .red
        case .shortBreak: .green
        case .longBreak: .green
        }
    }

    var isBreak: Bool {
        self == .shortBreak || self == .longBreak
    }
}
