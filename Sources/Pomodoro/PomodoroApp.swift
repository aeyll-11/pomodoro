import SwiftUI
import SwiftData

@main
struct PomodoroApp: App {
    var body: some Scene {
        MenuBarExtra("Pomodoro", systemImage: "circle.fill") {
            Text("Pomodoro Timer")
        }
    }
}
