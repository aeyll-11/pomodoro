import AppKit
import SwiftUI

final class FloatingPanelController {
    private var panel: NSPanel?

    var isVisible: Bool { panel?.isVisible ?? false }

    func show(timerManager: TimerManager, settings: SettingsManager, tasks: TaskManager) {
        if let panel {
            panel.orderFront(nil)
            return
        }

        let hostingView = NSHostingView(
            rootView: FloatingWidgetView(timer: timerManager, settings: settings, tasks: tasks)
        )

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 60),
            styleMask: [.nonactivatingPanel, .hudWindow],
            backing: .buffered,
            defer: false
        )

        panel.contentView = hostingView
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true

        // Restore saved position or center on screen
        let defaults = UserDefaults.standard
        if let x = defaults.object(forKey: "widgetX") as? Double,
           let y = defaults.object(forKey: "widgetY") as? Double {
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        } else {
            panel.center()
        }

        panel.orderFront(nil)
        self.panel = panel

        // Save position on move
        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: panel,
            queue: .main
        ) { _ in
            let origin = panel.frame.origin
            defaults.set(origin.x, forKey: "widgetX")
            defaults.set(origin.y, forKey: "widgetY")
        }
    }

    func close() {
        panel?.close()
        panel = nil
    }
}
