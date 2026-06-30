import Foundation
import SwiftData

@Observable
final class TaskManager {
    private let context: ModelContext
    private var tasks: [TaskItem] = []

    init(container: ModelContainer) {
        self.context = ModelContext(container)
        reload()
    }

    var activeTasks: [TaskItem] {
        tasks.filter { !$0.isDone }.sorted { $0.order < $1.order }
    }

    var doneTasks: [TaskItem] {
        tasks.filter { $0.isDone }
            .sorted { ($0.completedDate ?? .distantPast) > ($1.completedDate ?? .distantPast) }
    }

    var currentTask: TaskItem? {
        tasks.first { $0.isCurrent && !$0.isDone }
    }

    func reload() {
        tasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
    }

    func add(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let nextOrder = (tasks.map(\.order).max() ?? -1) + 1
        context.insert(TaskItem(title: trimmed, order: nextOrder))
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
        for t in tasks where !t.isDone { t.isCurrent = (t.id == task.id) }
        save()
        reload()
    }

    func clearCompleted() {
        for t in tasks where t.isDone { context.delete(t) }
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
