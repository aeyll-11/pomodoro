import Foundation
import SwiftData

@Observable
@MainActor
final class TaskManager {
    private let context: ModelContext

    // Stored (not computed) so SwiftUI — including the MenuBarExtra window —
    // reliably re-renders when they change. reload() recomputes all three.
    private(set) var activeTasks: [TaskItem] = []
    private(set) var doneTasks: [TaskItem] = []
    private(set) var currentTask: TaskItem?

    init(container: ModelContainer) {
        // Use the container's main context (the same one MenuBarView's @Query
        // observes) so panel mutations refresh the list immediately.
        self.context = container.mainContext
        reload()
    }

    func reload() {
        let all = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        activeTasks = all.filter { !$0.isDone }.sorted { $0.order < $1.order }
        doneTasks = all.filter { $0.isDone }
            .sorted { ($0.completedDate ?? .distantPast) > ($1.completedDate ?? .distantPast) }
        currentTask = all.first { $0.isCurrent && !$0.isDone }
    }

    func add(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let maxOrder = (activeTasks + doneTasks).map(\.order).max() ?? -1
        context.insert(TaskItem(title: trimmed, order: maxOrder + 1))
        save()
        reload()
    }

    func toggleDone(_ task: TaskItem) {
        task.isDone.toggle()
        if task.isDone {
            task.completedDate = Date()
            task.isCurrent = false
        } else {
            task.completedDate = nil
        }
        save()
        reload()
    }

    func setCurrent(_ task: TaskItem) {
        guard !task.isDone else { return }
        for t in activeTasks { t.isCurrent = (t.id == task.id) }
        save()
        reload()
    }

    func clearCompleted() {
        for t in doneTasks { context.delete(t) }
        save()
        reload()
    }

    func delete(_ task: TaskItem) {
        context.delete(task)
        save()
        reload()
    }

    private func save() {
        try? context.save()
    }
}
