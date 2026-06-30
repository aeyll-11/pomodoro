import Foundation
import SwiftData
import Testing
@testable import Pomodoro

@Suite("TaskManager")
@MainActor
struct TaskManagerTests {
    func makeManager() throws -> TaskManager {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: TaskItem.self, configurations: config)
        return TaskManager(container: container)
    }

    @Test func addCreatesActiveTask() throws {
        let m = try makeManager()
        m.add("Write report")
        #expect(m.activeTasks.count == 1)
        #expect(m.activeTasks.first?.title == "Write report")
        #expect(m.activeTasks.first?.isDone == false)
    }

    @Test func addIgnoresBlank() throws {
        let m = try makeManager()
        m.add("   ")
        m.add("")
        #expect(m.activeTasks.isEmpty)
    }

    @Test func toggleDoneArchivesAndStamps() throws {
        let m = try makeManager()
        m.add("Task A")
        let task = try #require(m.activeTasks.first)
        m.toggleDone(task)
        #expect(m.activeTasks.isEmpty)
        #expect(m.doneTasks.count == 1)
        #expect(m.doneTasks.first?.completedDate != nil)
    }

    @Test func toggleDoneClearsCurrent() throws {
        let m = try makeManager()
        m.add("Task A")
        let task = try #require(m.activeTasks.first)
        m.setCurrent(task)
        m.toggleDone(task)
        #expect(m.currentTask == nil)
    }

    @Test func setCurrentIsExclusive() throws {
        let m = try makeManager()
        m.add("A")
        m.add("B")
        let a = try #require(m.activeTasks.first { $0.title == "A" })
        let b = try #require(m.activeTasks.first { $0.title == "B" })
        m.setCurrent(a)
        #expect(m.currentTask?.title == "A")
        m.setCurrent(b)
        #expect(m.currentTask?.title == "B")
        #expect(m.activeTasks.filter { $0.isCurrent }.count == 1)
    }

    @Test func setCurrentNoOpOnDone() throws {
        let m = try makeManager()
        m.add("A")
        let a = try #require(m.activeTasks.first)
        m.toggleDone(a)
        m.setCurrent(a)
        #expect(m.currentTask == nil)
    }

    @Test func clearCompletedRemovesOnlyDone() throws {
        let m = try makeManager()
        m.add("A")
        m.add("B")
        let a = try #require(m.activeTasks.first { $0.title == "A" })
        m.toggleDone(a)
        m.clearCompleted()
        #expect(m.doneTasks.isEmpty)
        #expect(m.activeTasks.count == 1)
        #expect(m.activeTasks.first?.title == "B")
    }

    @Test func deleteRemovesTargetOnly() throws {
        let m = try makeManager()
        m.add("A")
        m.add("B")
        let a = try #require(m.activeTasks.first { $0.title == "A" })
        m.delete(a)
        #expect(m.activeTasks.count == 1)
        #expect(m.activeTasks.first?.title == "B")
    }

    @Test func activeTasksSortedByOrder() throws {
        let m = try makeManager()
        m.add("First")
        m.add("Second")
        #expect(m.activeTasks.map(\.title) == ["First", "Second"])
    }
}
