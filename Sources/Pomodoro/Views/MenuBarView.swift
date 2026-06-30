import SwiftUI
import SwiftData

struct MenuBarView: View {
    @Bindable var timer: TimerManager
    @Bindable var settings: SettingsManager
    @Bindable var tasks: TaskManager
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<PomodoroSession> { session in
            session.completed && session.phaseRaw == "work"
        },
        sort: \PomodoroSession.startDate,
        order: .reverse
    ) private var allWorkSessions: [PomodoroSession]
    @Query(sort: \TaskItem.order, order: .forward) private var allTasks: [TaskItem]

    var showWidget: Binding<Bool>
    @State private var newTaskTitle = ""

    private var activeTasks: [TaskItem] {
        allTasks.filter { !$0.isDone }
    }

    private var doneTasks: [TaskItem] {
        allTasks.filter { $0.isDone }
            .sorted { ($0.completedDate ?? .distantPast) > ($1.completedDate ?? .distantPast) }
    }

    private var todayCount: Int {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        return allWorkSessions.filter { $0.startDate >= startOfDay }.count
    }

    private func addTask() {
        tasks.add(newTaskTitle)
        newTaskTitle = ""
    }

    var body: some View {
        VStack(spacing: 12) {
            // Phase + Time
            VStack(spacing: 4) {
                Text(timer.phase.label)
                    .font(.caption)
                    .foregroundStyle(timer.phase.color)
                    .textCase(.uppercase)

                Text(TimeFormatting.format(seconds: timer.remainingSeconds))
                    .font(.system(size: 36, weight: .light, design: .monospaced))

                if timer.totalSeconds > 0 {
                    ProgressView(value: timer.progress)
                        .tint(timer.phase.color)
                }
            }

            // Controls
            HStack(spacing: 16) {
                if timer.phase == .idle {
                    Button("Start") { timer.start() }
                        .keyboardShortcut(.return, modifiers: [])
                } else {
                    if timer.isRunning {
                        Button("Pause") { timer.pause() }
                    } else {
                        Button("Resume") { timer.resume() }
                    }
                    Button("Skip") { timer.skip() }
                    Button("Reset") { timer.reset() }
                }
            }
            .buttonStyle(.bordered)

            Divider()

            // Preset picker
            HStack {
                Text("Preset:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("", selection: $settings.selectedPreset) {
                    ForEach(TimerPreset.allPresets) { preset in
                        Text(preset.name).tag(preset)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }

            // Today counter
            Text("Today: \(todayCount) pomodoros")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            // Tasks
            VStack(alignment: .leading, spacing: 6) {
                Text("Tasks")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 4) {
                    TextField("Add task…", text: $newTaskTitle)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .onSubmit { addTask() }

                    Button {
                        addTask()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if !activeTasks.isEmpty {
                    ScrollView {
                        VStack(spacing: 2) {
                            ForEach(activeTasks) { task in
                                HStack(spacing: 6) {
                                    Button {
                                        withAnimation(.snappy) { tasks.toggleDone(task) }
                                    } label: {
                                        Image(systemName: "circle")
                                    }
                                    .buttonStyle(.plain)

                                    Text(task.title)
                                        .font(.caption)
                                        .fontWeight(task.isCurrent ? .bold : .regular)
                                        .foregroundStyle(task.isCurrent ? Color.accentColor : .primary)
                                        .lineLimit(1)

                                    Spacer()
                                }
                                .contentShape(Rectangle())
                                .onTapGesture { withAnimation(.snappy) { tasks.setCurrent(task) } }
                                .contextMenu {
                                    Button("Delete", role: .destructive) {
                                        withAnimation(.snappy) { tasks.delete(task) }
                                    }
                                }
                                .transition(.move(edge: .leading).combined(with: .opacity))
                            }
                        }
                    }
                    .frame(height: min(CGFloat(activeTasks.count) * 22 + 4, 132))
                }

                if !doneTasks.isEmpty {
                    DisclosureGroup("Done (\(doneTasks.count))") {
                        VStack(spacing: 2) {
                            ForEach(doneTasks) { task in
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                    Text(task.title)
                                        .font(.caption)
                                        .strikethrough()
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .contextMenu {
                                    Button("Delete", role: .destructive) {
                                        tasks.delete(task)
                                    }
                                }
                            }
                            Button("Clear completed") {
                                withAnimation(.snappy) { tasks.clearCompleted() }
                            }
                            .buttonStyle(.plain)
                            .font(.caption)
                            .foregroundStyle(.red)
                        }
                    }
                    .font(.caption)
                }
            }

            Divider()

            // Toggle widget
            Toggle("Floating Widget", isOn: showWidget)
                .toggleStyle(.switch)
                .controlSize(.small)

            Divider()

            HStack {
                Button("Settings") {
                    SettingsWindow.show(settings: settings)
                }
                Spacer()
                Button("Stats") {
                    StatsWindow.show()
                }
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .buttonStyle(.plain)
            .font(.caption)
        }
        .padding()
        .frame(width: 220)
    }
}
