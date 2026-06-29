import SwiftUI
import SwiftData

struct StatsView: View {
    @Query(
        filter: #Predicate<PomodoroSession> { $0.completed && $0.phaseRaw == "work" },
        sort: \PomodoroSession.startDate,
        order: .reverse
    ) private var allSessions: [PomodoroSession]

    private var todayCount: Int {
        let start = Calendar.current.startOfDay(for: Date())
        return allSessions.filter { $0.startDate >= start }.count
    }

    private var last7Days: [(String, Int)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: today)!
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day)!
            let count = allSessions.filter { $0.startDate >= day && $0.startDate < nextDay }.count
            let label = calendar.shortWeekdaySymbols[calendar.component(.weekday, from: day) - 1]
            return (label, count)
        }
    }

    private var currentStreak: Int {
        let calendar = Calendar.current
        var streak = 0
        var checkDate = calendar.startOfDay(for: Date())
        // Check if today has any — if not, start from yesterday
        let todayStart = checkDate
        let todayEnd = calendar.date(byAdding: .day, value: 1, to: todayStart)!
        let hasToday = allSessions.contains { $0.startDate >= todayStart && $0.startDate < todayEnd }
        if !hasToday {
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        }
        while true {
            let dayStart = checkDate
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)!
            let hasSession = allSessions.contains { $0.startDate >= dayStart && $0.startDate < dayEnd }
            if hasSession {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else {
                break
            }
        }
        return streak
    }

    var body: some View {
        VStack(spacing: 16) {
            // Today
            VStack(spacing: 4) {
                Text("\(todayCount)")
                    .font(.system(size: 48, weight: .ultraLight, design: .rounded))
                Text("pomodoros today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // 7-day chart
            VStack(alignment: .leading, spacing: 4) {
                Text("Last 7 Days")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(last7Days, id: \.0) { day, count in
                        VStack(spacing: 4) {
                            Text("\(count)")
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.red.opacity(0.7))
                                .frame(width: 24, height: max(4, CGFloat(count) * 12))
                            Text(day)
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }

            Divider()

            // Stats row
            HStack(spacing: 24) {
                VStack {
                    Text("\(currentStreak)")
                        .font(.title2.weight(.medium))
                    Text("streak")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                VStack {
                    Text("\(allSessions.count)")
                        .font(.title2.weight(.medium))
                    Text("lifetime")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .frame(width: 280)
    }
}

enum StatsWindow {
    private static var window: NSWindow?

    static func show() {
        if let window, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let view = StatsView()
            .modelContainer(for: PomodoroSession.self)
        let hostingView = NSHostingView(rootView: view)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 280, height: 350),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentView = hostingView
        window.title = "Pomodoro Stats"
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }
}
