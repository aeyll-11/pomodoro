import AppKit
import Foundation
import UserNotifications

final class NotificationManager {
    private let settings: SettingsManager

    init(settings: SettingsManager) {
        self.settings = settings
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func sendPhaseComplete(phase: TimerPhase, nextPhase: TimerPhase) {
        if settings.notificationEnabled {
            sendSystemNotification(phase: phase, nextPhase: nextPhase)
        }
        if settings.soundEnabled {
            playSound()
        }
    }

    private func sendSystemNotification(phase: TimerPhase, nextPhase: TimerPhase) {
        let content = UNMutableNotificationContent()
        content.title = "\(phase.label) Complete"
        content.body = "Time for \(nextPhase.label)"
        if settings.soundEnabled {
            content.sound = .default
        }

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func playSound() {
        NSSound.beep()
    }
}
