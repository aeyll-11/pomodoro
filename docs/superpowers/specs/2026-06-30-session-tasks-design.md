# Session Tasks — Design

**Date:** 2026-06-30
**Status:** Approved

## Goal

Add a persistent checklist to the Pomodoro app so the user can configure and track
what they intend to do. Tasks are managed in the menu bar panel, and the one marked
"current" is shown on the floating widget while the timer runs.

## User-facing behavior

- Add a task by typing in a text field and pressing Enter.
- Active tasks show as checkable rows. Tapping a row (not the checkbox) marks it the
  **current** task; only one task is current at a time.
- Checking a task's checkbox marks it done: it leaves the active list and moves into a
  collapsed **`Done (N)`** section. If it was the current task, current is cleared.
- The Done section has a **Clear completed** button that deletes all done tasks.
- Delete a single task via a right-click **context menu** → Delete.
- The floating widget shows the current task's title under the timer, truncated;
  nothing is shown when there is no current task.

Out of scope (YAGNI): due dates, subtasks, drag-to-reorder, linking tasks to recorded
`PomodoroSession` rows.

## Data model

New SwiftData model `TaskItem`:

| field | type | notes |
|-------|------|-------|
| `id` | `UUID` | identity |
| `title` | `String` | user text |
| `isDone` | `Bool` | false = active, true = archived |
| `isCurrent` | `Bool` | at most one true across all tasks |
| `order` | `Int` | insertion order for stable sort |
| `createdDate` | `Date` | set on add |
| `completedDate` | `Date?` | set when checked done, nil otherwise |

Sorting: active tasks by `order` ascending; done tasks by `completedDate` descending.

## Components

### TaskManager (`@Observable`)

Owns a single `ModelContext` and is the one source of truth for task state, so the
floating widget (an `NSPanel` outside SwiftUI's `.modelContainer` environment) can read
the current task without a `@Query`. Mirrors the existing standalone-context pattern in
`SessionRecorder`.

Exposes:
- `activeTasks: [TaskItem]` — `isDone == false`, sorted by `order`.
- `doneTasks: [TaskItem]` — `isDone == true`, sorted by `completedDate` desc.
- `currentTask: TaskItem?` — the `isCurrent == true` task, if any.

Methods:
- `add(_ title: String)` — ignores blank/whitespace-only; assigns next `order`,
  `createdDate = now`.
- `toggleDone(_ task:)` — flips `isDone`. On done: `completedDate = now`, and if the task
  was current, clear `isCurrent`. On un-done (from Done section, future-proof): clear
  `completedDate`.
- `setCurrent(_ task:)` — sets this task `isCurrent = true` and all others false. No-op if
  the task is done.
- `clearCompleted()` — deletes all `isDone == true` tasks.
- `delete(_ task:)` — deletes one task.

All mutations call `try? context.save()`.

### Schema wiring

Create one `ModelContainer` for `[PomodoroSession.self, TaskItem.self]` in
`PomodoroApp.init()`. Inject it:
- as `.modelContainer(container)` on `MenuBarView` (replaces the current
  `.modelContainer(for: PomodoroSession.self)`),
- into `SessionRecorder` (replaces its own `try? ModelContainer(...)`),
- into a new `TaskManager(container:)`.

This consolidates the currently scattered per-component containers onto one store, which
is required for the panel and widget to see the same task data live.

### MenuBarView — Tasks section

Added below the existing controls. Layout:
- Add field: `TextField("Add task…")` with `.onSubmit { taskManager.add(...) }`.
- Active list: `ForEach(taskManager.activeTasks)` rows. Each row:
  - checkbox button → `toggleDone(task)`
  - title text; bold/tinted when `isCurrent`
  - whole row `.onTapGesture { taskManager.setCurrent(task) }`
  - `.contextMenu { Button("Delete", role: .destructive) { delete(task) } }`
- Done disclosure: `DisclosureGroup("Done (\(doneTasks.count))")` collapsed by default,
  listing done rows (strikethrough title) and a **Clear completed** button.

Panel width stays 220; the list uses a bounded height with scroll when long.

### FloatingWidgetView — current task

`taskManager` passed in alongside `timer` and `settings`. Under the time/ring area,
when `taskManager.currentTask` is non-nil, show its `title` in a caption font, single
line, truncated. Widget width logic unchanged.

### FloatingPanelController / PomodoroApp

`show(timerManager:settings:tasks:)` gains the `tasks` parameter and passes it to
`FloatingWidgetView`. `PomodoroApp` constructs `TaskManager` from the shared container
and threads it into `MenuBarView` and the panel.

## Error handling

- Blank task titles are rejected in `add`.
- All SwiftData writes use `try?` and are best-effort; a failed save does not crash —
  consistent with existing app behavior (`SessionRecorder`, `SettingsManager`).
- `ModelContainer` creation failure: fall back to an in-memory container so the UI still
  runs (tasks won't persist across launch, but no crash).

## Testing

Unit tests against `TaskManager` backed by an in-memory `ModelContainer`:
- `add` creates an active task; blank input is ignored.
- `toggleDone` moves a task to done, stamps `completedDate`, clears current if it was
  current.
- `setCurrent` makes exactly one task current; calling on a second task moves current.
- `clearCompleted` removes only done tasks.
- `delete` removes the target task only.
- Sorting: `activeTasks` by order asc, `doneTasks` by completedDate desc.
