import Foundation
import LucideSwift
import SwiftData

/// Describes a task sheet the user
/// can create to group tasks
@Model
final class TaskSheetModel: Identifiable, BaseModel {

  @MainActor
  private static var _undoManagers: [TaskSheetModel.ID: TaskSheetUndoManager] = [:]

  private(set) var name: String = ""
  private(set) var tagline: String = ""
  private(set) var iconName: String = LucideIconName.notebook.rawValue
  private(set) var binnedDate: Date?

  @Relationship(
    deleteRule: .cascade,
    inverse: \TaskModel.sheet
  )
  var tasks: [TaskModel] = []

  private(set) var createDate: Date = Date.now
  var updateDate: Date = Date.now

  /// The undo manager used to undo and redo
  /// changes made to the task sheet and its tasks
  @MainActor
  var undoManager: TaskSheetUndoManager {

    // Check if there is an existing undo
    // manager first before creating a new one
    if let manager = Self._undoManagers[self.id] {
      return manager
    }

    let newManager = TaskSheetUndoManager()
    Self._undoManagers[self.id] = newManager

    return newManager
  }

  /// The task sheet icon falling back to the default
  /// icon if the stored icon no longer exists
  var icon: LucideIconName {
    LucideIconName(rawValue: self.iconName) ?? .notebook
  }

  /// The tasks assigned to the sheet
  /// that haven't been moved to the bin
  var unbinnedTasks: [TaskModel] {
    self.tasks.filter { $0.binnedDate == nil }
  }

  /// The most recent date calculated based on its own
  /// `updateDate` or any of its tasks `updateDate`
  var activityDate: Date {
    self.tasks.reduce(self.updateDate) { date, task in
      max(date, task.updateDate)
    }
  }

  /// The number of active tasks assigned to
  /// the sheet that are yet to be completed
  var activeCount: Int {
    self.unbinnedTasks.count { $0.isCompleted == false }
  }

  /// The number of overdue tasks
  /// that are assigned to the sheet
  var overdueCount: Int {
    self.unbinnedTasks.count { task in
      (
        task.isCompleted == false &&
        task.schedule == .overdue
      )
    }
  }

  /// The number of tasks due today
  /// that are assigned to the sheet
  var todayCount: Int {
    self.unbinnedTasks.count { task in
      (
        task.isCompleted == false &&
        task.schedule == .today
      )
    }
  }

  /// Initialises a new task sheet with a
  /// given `name`, `tagline` and `icon`
  init(
    name: String,
    tagline: String,
    icon: LucideIconName
  ) {
    self.name = name
    self.tagline = tagline
    self.iconName = icon.rawValue
    self.tasks = []
    self.createDate = .now
    self.updateDate = .now
  }

  /// Used to update the task sheet with
  /// a given `name`, `tagline` and `icon`
  @MainActor
  func update(
    name: String,
    tagline: String,
    icon: LucideIconName
  ) -> Void {
    self._update(\.name, to: name)
    self._update(\.tagline, to: tagline)
    self._update(\.iconName, to: icon.rawValue)
  }

  /// Used to assign the given `tasks` to the
  /// sheet and insert them so they persist
  @MainActor
  func addTasks(_ tasks: [TaskModel]) -> Void {
    tasks.forEach { task in

      // Assign each task to the sheet and insert
      // it so it only persists once added
      task.assign(to: self)
      self.modelContext?.insert(task)
    }

    // Move the tasks to the bin if the
    // user chooses to undo adding them
    self._recordChange {
      tasks.forEach { $0.bin() }
    }

    // Immediately save so
    // the data persists
    try? self.modelContext?.save()
  }

  /// Used to complete all of the tasks
  /// in the sheet that are still active
  @MainActor
  func completeAllTasks() -> Void {
    self.unbinnedTasks
      .filter { $0.isCompleted == false }
      .forEach { $0.update(completedDate: .now) }
  }

  /// Used to move the task sheet
  /// and its tasks to the bin
  func bin() -> Void {
    self.binnedDate = .now

    // Immediately save so the
    // sheet removal persists
    try? self.modelContext?.save()
  }

  /// Used to restore the task sheet
  /// and its tasks from the bin
  func restore() -> Void {
    self.updateDate = .now
    self.binnedDate = nil

    try? self.modelContext?.save()
  }

  /// Used to permanently delete the task
  /// sheet and clear its undo history
  @MainActor
  func delete() -> Void {
    self.clearUndoHistory()

    // Delete and immediately save so the delete
    // persists, the tasks will cascade delete
    self.modelContext?.delete(self)
    try? self.modelContext?.save()
  }

  /// Used to clear the entire
  /// task sheet undo history
  @MainActor
  func clearUndoHistory() -> Void {
    Self._undoManagers[self.id]?.removeAllActions()
  }
}
