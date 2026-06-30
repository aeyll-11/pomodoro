# Session Tasks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a persistent SwiftData-backed task checklist managed in the menu bar panel, with the "current" task shown on the floating widget.

**Architecture:** A new `TaskItem` `@Model` plus a `TaskManager` `@Observable` that owns a `ModelContext` and holds a reloaded `tasks` array (so SwiftUI observes changes and the AppKit-hosted widget can read state without `@Query`). One shared `ModelContainer` for `PomodoroSession` + `TaskItem` is created in `PomodoroApp` and injected into the panel, `SessionRecorder`, and `TaskManager`.

**Tech Stack:** Swift, SwiftUI, SwiftData, Swift Testing (`import Testing`).

## Global Constraints

- Platform: macOS 14+ (`Package.swift` `platforms: [.macOS(.v14)]`).
- Tests use the Swift Testing framework (`@Suite`, `@Test`, `#expect`), not XCTest.
- Run tests with: `swift test`.
- SwiftData writes are best-effort `try?` (match existing `SessionRecorder` / `SettingsManager` style); no crashing on save failure.
- Container creation falls back to in-memory on failure (never crash on launch).
- `@Model` types: `import Foundation` + `import SwiftData`.

---

### Task 1: TaskItem model + TaskManager

**Files:**
- Create: `Sources/Pomodoro/Models/TaskItem.swift`
- Create: `Sources/Pomodoro/Managers/TaskManager.swift`
- Test: `Tests/PomodoroTests/TaskManagerTests.swift`

**Interfaces:**
- Consumes: nothing (first task).
- Produces:
  - `TaskItem` `@Model`: `init(title: String, order: Int)`; properties `id: UUID`, `title: String`, `isDone: Bool`, `isCurrent: Bool`, `order: Int`, `createdDate: Date`, `completedDate: Date?`.
  - `TaskManager` `@Observable`: `init(container: ModelContainer)`; `var activeTasks: [TaskItem]`, `var doneTasks: [TaskItem]`, `var currentTask: TaskItem?`; methods `add(_ title: String)`, `toggleDone(_ task: TaskItem)`, `setCurrent(_ task: TaskItem)`, `clearCompleted()`, `delete(_ task: TaskItem)`, `reload()`.

- [ ] **Step 1: Create the model**

`Sources/Pomodoro/Models/TaskItem.swift`:

```swift
import Foundation
import SwiftData

@Model
final class TaskItem {
    var id: UUID
    var title: String
    var isDone: Bool
    var isCurrent: Bool
    var order: Int
    var createdDate: Date
    var completedDate: Date?

    init(title: String, order: Int) {
        self.id = UUID()
        self.title = title
        self.isDone = false
        self.isCurrent = false
        self.order = order
        self.createdDate = Date()
        self.completedDate = nil
    }
}
```

- [ ] **Step 2: Write the failing tests**

`Tests/PomodoroTests/TaskManagerTests.swift`:

```swift
import Foundation
import SwiftData
import Testing
@testable import Pomodoro

@Suite("TaskManager")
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
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `swift test --filter TaskManager`
Expected: FAIL — `cannot find 'TaskManager' in scope`.

- [ ] **Step 4: Implement TaskManager**

`Sources/Pomodoro/Managers/TaskManager.swift`:

```swift
import Foundation
import SwiftData

@Observable
final class TaskManager {
    private let context: ModelContext
    private(set) var tasks: [TaskItem] = []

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
        for t in tasks { t.isCurrent = (t.id == task.id) }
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
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `swift test --filter TaskManager`
Expected: PASS (9 tests).

- [ ] **Step 6: Commit**

```bash
git add Sources/Pomodoro/Models/TaskItem.swift Sources/Pomodoro/Managers/TaskManager.swift Tests/PomodoroTests/TaskManagerTests.swift
git commit -m "feat: TaskItem model and TaskManager with tests"
```

---

### Task 2: Shared ModelContainer wiring

**Files:**
- Modify: `Sources/Pomodoro/PomodoroApp.swift`

**Interfaces:**
- Consumes: `TaskItem` (Task 1), `TaskManager(container:)` (Task 1).
- Produces:
  - `PomodoroApp` holds `let modelContainer: ModelContainer` and `@State private var taskManager: TaskManager`.
  - `SessionRecorder.init(container: ModelContainer, timerManager:notificationManager:settings:)` — now takes the container instead of creating its own.

- [ ] **Step 1: Add a shared container factory and store it in PomodoroApp**

In `Sources/Pomodoro/PomodoroApp.swift`, add a stored container property and build it in `init()`. Replace the `init()` body so it constructs one container and threads it through. Full new top of `PomodoroApp`:

```swift
@main
struct PomodoroApp: App {
    @State private var timerManager: TimerManager
    @State private var settingsManager: SettingsManager
    @State private var notificationManager: NotificationManager
    @State private var sessionRecorder: SessionRecorder?
    @State private var taskManager: TaskManager
    @State private var showWidget = false
    @State private var panelController: FloatingPanelController?

    private let modelContainer: ModelContainer

    init() {
        let settings = SettingsManager()
        let timer = TimerManager(settings: settings)
        let notifications = NotificationManager(settings: settings)
        let container = Self.makeContainer()

        notifications.requestPermission()

        _timerManager = State(initialValue: timer)
        _settingsManager = State(initialValue: settings)
        _notificationManager = State(initialValue: notifications)
        _taskManager = State(initialValue: TaskManager(container: container))
        _sessionRecorder = State(initialValue: SessionRecorder(
            container: container,
            timerManager: timer,
            notificationManager: notifications,
            settings: settings
        ))
        self.modelContainer = container
    }

    private static func makeContainer() -> ModelContainer {
        if let container = try? ModelContainer(for: PomodoroSession.self, TaskItem.self) {
            return container
        }
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try! ModelContainer(for: PomodoroSession.self, TaskItem.self, configurations: config)
    }
```

- [ ] **Step 2: Use the shared container in the MenuBarExtra**

In the same file, replace `.modelContainer(for: PomodoroSession.self)` on `MenuBarView` with `.modelContainer(modelContainer)`. The `MenuBarExtra` content closure becomes:

```swift
        MenuBarExtra {
            MenuBarView(
                timer: timerManager,
                settings: settingsManager,
                tasks: taskManager,
                showWidget: $showWidget
            )
            .modelContainer(modelContainer)
            .onChange(of: showWidget) { _, visible in
                if visible {
                    if panelController == nil {
                        panelController = FloatingPanelController()
                    }
                    panelController?.show(
                        timerManager: timerManager,
                        settings: settingsManager,
                        tasks: taskManager
                    )
                } else {
                    panelController?.close()
                }
            }
        } label: {
```

(Note: `MenuBarView` gains a `tasks:` param in Task 3 and `FloatingPanelController.show` gains `tasks:` in Task 4. This file is committed together with those, see Step 4.)

- [ ] **Step 3: Update SessionRecorder to accept the container**

In the same file, change `SessionRecorder.init` to take the container instead of creating its own. Replace its first two lines:

```swift
    init(container: ModelContainer, timerManager: TimerManager, notificationManager: NotificationManager, settings: SettingsManager) {
        let container = container
        self.modelContainer = container
```

with the parameter wired directly (drop the `try? ModelContainer(...)` line):

```swift
    init(container: ModelContainer, timerManager: TimerManager, notificationManager: NotificationManager, settings: SettingsManager) {
        self.modelContainer = container
```

- [ ] **Step 4: Build (deferred full compile)**

This task does not compile alone because Tasks 3 and 4 add the `tasks:` params referenced in Step 2. Verify the model/container code in isolation by building only after Task 4. For now confirm no typos:

Run: `swift build 2>&1 | grep -i "TaskManager\|ModelContainer\|makeContainer" || echo "no container-name errors"`
Expected: errors only about `MenuBarView` / `show` argument `tasks:` (resolved in Tasks 3–4), not about `TaskManager` or `makeContainer`.

- [ ] **Step 5: Commit (with Tasks 3 & 4)**

Do not commit separately — Step 5 commit happens at the end of Task 4 so the project compiles. Mark this task's steps done and proceed to Task 3.

---

### Task 3: MenuBarView Tasks section

**Files:**
- Modify: `Sources/Pomodoro/Views/MenuBarView.swift`

**Interfaces:**
- Consumes: `TaskManager` with `activeTasks`, `doneTasks`, `add`, `toggleDone`, `setCurrent`, `clearCompleted`, `delete` (Task 1).
- Produces: `MenuBarView` gains `@Bindable var tasks: TaskManager` parameter.

- [ ] **Step 1: Add the `tasks` parameter and a draft-text state**

In `Sources/Pomodoro/Views/MenuBarView.swift`, add below the existing `@Bindable var settings`:

```swift
    @Bindable var tasks: TaskManager
```

And add a state field for the add-field text, below `var showWidget: Binding<Bool>`:

```swift
    @State private var newTaskTitle = ""
```

- [ ] **Step 2: Insert the Tasks section UI**

In `body`, insert this block immediately before the `Divider()` that precedes the `Toggle("Floating Widget"...)`:

```swift
            Divider()

            // Tasks
            VStack(alignment: .leading, spacing: 6) {
                Text("Tasks")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                TextField("Add task…", text: $newTaskTitle)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                    .onSubmit {
                        tasks.add(newTaskTitle)
                        newTaskTitle = ""
                    }

                if !tasks.activeTasks.isEmpty {
                    ScrollView {
                        VStack(spacing: 2) {
                            ForEach(tasks.activeTasks) { task in
                                HStack(spacing: 6) {
                                    Button {
                                        tasks.toggleDone(task)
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
                                .onTapGesture { tasks.setCurrent(task) }
                                .contextMenu {
                                    Button("Delete", role: .destructive) {
                                        tasks.delete(task)
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxHeight: 120)
                }

                if !tasks.doneTasks.isEmpty {
                    DisclosureGroup("Done (\(tasks.doneTasks.count))") {
                        VStack(spacing: 2) {
                            ForEach(tasks.doneTasks) { task in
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
                            Button("Clear completed") { tasks.clearCompleted() }
                                .buttonStyle(.plain)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                    .font(.caption)
                }
            }
```

- [ ] **Step 3: Verify (build happens in Task 4)**

`MenuBarView` is now correct but `PomodoroApp` (Task 2) and the panel call (Task 4) must align before the project links. No standalone run here.

Run: `swift build 2>&1 | grep -i "MenuBarView" || echo "no MenuBarView errors"`
Expected: no errors mentioning `MenuBarView` member/argument problems (remaining errors are the panel `show(tasks:)` from Task 4).

---

### Task 4: Floating widget current task + panel threading

**Files:**
- Modify: `Sources/Pomodoro/Views/FloatingPanelController.swift`
- Modify: `Sources/Pomodoro/Views/FloatingWidgetView.swift`

**Interfaces:**
- Consumes: `TaskManager.currentTask` (Task 1); `FloatingWidgetView(timer:settings:)` existing.
- Produces: `FloatingPanelController.show(timerManager:settings:tasks:)`; `FloatingWidgetView` gains `var tasks: TaskManager`.

- [ ] **Step 1: Thread `tasks` through the panel controller**

In `Sources/Pomodoro/Views/FloatingPanelController.swift`, update the `show` signature and the hosting view. Replace:

```swift
    func show(timerManager: TimerManager, settings: SettingsManager) {
        if let panel {
            panel.orderFront(nil)
            return
        }

        let hostingView = NSHostingView(
            rootView: FloatingWidgetView(timer: timerManager, settings: settings)
        )
```

with:

```swift
    func show(timerManager: TimerManager, settings: SettingsManager, tasks: TaskManager) {
        if let panel {
            panel.orderFront(nil)
            return
        }

        let hostingView = NSHostingView(
            rootView: FloatingWidgetView(timer: timerManager, settings: settings, tasks: tasks)
        )
```

- [ ] **Step 2: Add the `tasks` property and current-task display**

In `Sources/Pomodoro/Views/FloatingWidgetView.swift`, add the property below `var settings: SettingsManager`:

```swift
    var tasks: TaskManager
```

Then show the current task title. The current widget body is an `HStack` with a progress ring, time, optional image, and `Spacer()`. Wrap the time text so the current task appears under it. Locate the `VStack` / `Text` showing the time block and add, directly under the time text inside its vertical container, this view:

```swift
                if let current = tasks.currentTask {
                    Text(current.title)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: 90, alignment: .leading)
                }
```

If the time text is not already inside a `VStack`, wrap it:

```swift
            VStack(alignment: .leading, spacing: 1) {
                Text(TimeFormatting.format(seconds: timer.remainingSeconds))
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                if let current = tasks.currentTask {
                    Text(current.title)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: 90, alignment: .leading)
                }
            }
```

(Match the existing font size/design used for the widget's time text; keep the task line at size 9.)

- [ ] **Step 3: Build the whole project**

Run: `swift build`
Expected: `Build complete!` with no errors. (Tasks 2, 3, 4 now align.)

- [ ] **Step 4: Run the full test suite**

Run: `swift test`
Expected: all suites pass, including the 9 `TaskManager` tests and existing tests.

- [ ] **Step 5: Manual verification**

Run: `./scripts/build-app.sh && open .build/Pomodoro.app`

Check:
- Menu bar panel shows a **Tasks** section with an add field.
- Typing a task + Enter adds an active row; the field clears.
- Tapping a row bolds/tints it (current); tapping another moves the highlight.
- Checking the circle moves the task into **Done (N)**; the highlight clears if it was current.
- **Clear completed** empties the Done section.
- Right-click a row → **Delete** removes only that row.
- Turn on the **Floating Widget**; the current task title appears under the timer and updates when you change the current task.

- [ ] **Step 6: Commit**

```bash
git add Sources/Pomodoro/PomodoroApp.swift Sources/Pomodoro/Views/MenuBarView.swift Sources/Pomodoro/Views/FloatingPanelController.swift Sources/Pomodoro/Views/FloatingWidgetView.swift
git commit -m "feat: session tasks checklist in panel and widget"
```

---

## Notes for the Xcode app target (Desktop/Pomodoro)

The unit tests run under SwiftPM (`swift test`). When you add these new files to the
Xcode app target for release, include `TaskItem.swift` and `TaskManager.swift` in the
target's Compile Sources, same as the other source files.
