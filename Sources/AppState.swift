import Foundation
import LucideSwift
import SwiftData
import SwiftUI

/// Used to store state for
/// the entire app
@Observable
final class AppState {

  /// Describes what the user has
  /// currently selected for navigation
  enum NavSelection: Hashable {
    case taskSheet(_ id: TaskSheetModel.ID)
  }

  /// Describes which modal the user
  /// currently has presented
  enum ModalSelection: Identifiable, Hashable {
    case createTaskSheet
    case editTaskSheet(_ sheet: TaskSheetModel)
    case editTask(_ task: TaskModel)
    case reviewTasks
    case settings

    var id: Self {
      self
    }
  }

  private let _context: ModelContext
  private let _captureManager: TaskCaptureManager
  private var _selectedDay: Date

  var navVisibility: NavigationSplitViewVisibility
  var navSelection: NavSelection?
  var modalSelection: ModalSelection?

  var taskFocus: TaskFilter
  var taskInput: String
  var revealedTaskId: TaskModel.ID?

  var isSearching: Bool
  var searchText: String
  var searchScope: TaskSearchScope

  var isCapturing: Bool
  var capturedTasks: [TaskModel]
  var captureError: TaskCaptureError?

  /// The currently selected task sheet
  /// if the user has one selected
  var selectedTaskSheet: TaskSheetModel? {
    guard case .taskSheet(let id) = self.navSelection else {
      return nil
    }

    // Define the descriptor to fetch
    // the task sheet via its ID
    let descriptor = FetchDescriptor<TaskSheetModel>(
      predicate: #Predicate { $0.id == id }
    )

    return try? self._context
      .fetch(descriptor)
      .first
  }

  /// The day selected in the home day picker, falling
  /// back to today if the selected day is now in the past
  var selectedDay: Date {
    get {
      let today = Calendar
        .current
        .startOfDay(for: .now)

      return max(self._selectedDay, today)
    }
    set {
      self._selectedDay = newValue
    }
  }

  /// Whether the user is part way through capturing
  /// tasks, including reviewing them or seeing an error
  var isCaptureActive: Bool {
    (
      self.isCapturing == true ||
      self.modalSelection == .reviewTasks ||
      self.captureError != nil
    )
  }

  /// Initialises the `AppState` with a given model context
  /// and the manager used to capture tasks
  init(
    context: ModelContext,
    captureManager: TaskCaptureManager
  ) {
    self._context = context
    self._captureManager = captureManager
    self._selectedDay = Calendar.current.startOfDay(for: .now)

    self.navVisibility = .doubleColumn
    self.navSelection = nil
    self.modalSelection = nil

    self.taskFocus = .all
    self.taskInput = ""
    self.revealedTaskId = nil

    self.isSearching = false
    self.searchText = ""
    self.searchScope = .all

    self.isCapturing = false
    self.capturedTasks = []
    self.captureError = nil
  }

  /// Used to create and save a new task sheet
  /// with a given `name`, `tagline` and `icon`
  func createTaskSheet(
    name: String,
    tagline: String,
    icon: LucideIconName
  ) -> Void {
    let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
    let trimmedTagline = tagline.trimmingCharacters(in: .whitespacesAndNewlines)

    // Check if the trimmed name
    // is empty and if so return
    if trimmedName.isEmpty == true {
      return
    }

    let newSheet = TaskSheetModel(
      name: trimmedName,
      tagline: trimmedTagline,
      icon: icon
    )

    // Insert and immediately save the
    // new task sheet so it persists
    self._context.insert(newSheet)
    try? self._context.save()

    // Set the navigation selection state
    // to the new task sheet
    self.navSelection = .taskSheet(newSheet.id)
  }

  /// Used to delete a given task `sheet`
  /// and clear any state referencing it
  func deleteTaskSheet(_ sheet: TaskSheetModel) -> Void {

    // Clear the navigation selection if the user
    // is viewing the task sheet being deleted
    if (self.navSelection == .taskSheet(sheet.id)) {
      self.navSelection = nil
    }

    // Delete and immediately save so the removal
    // persists, tasks will cascade delete
    self._context.delete(sheet)
    try? self._context.save()
  }

  /// Used to start the
  /// capture session
  func startCaptureSession() -> Void {
    self._captureManager.startSession()
  }

  /// Used to capture tasks from the task input and present
  /// them for the user to review, or set an error if it fails
  func captureTasks(shouldReview: Bool) async -> Void {
    guard let sheet = self.selectedTaskSheet else {
      return
    }

    self.isCapturing = true

    // Reset the capturing state and start a new session once the
    // capture finishes, even if it fails, so a new session is ready
    defer {
      self.isCapturing = false
      self._captureManager.startSession()
    }

    do {
      self.capturedTasks = try await self._captureManager.capture(
        from: self.taskInput,
        in: sheet
      )

      // Check if the user should review
      // the tasks first or not
      if (shouldReview == true) {
        self.modalSelection = .reviewTasks
        return
      }

      self.addConfirmedTasks()
    }
    catch let error as TaskCaptureError {

      // If the error is already a task
      // capture error then keep it as is
      print("Failed to capture tasks: \(error)")
      self.captureError = error
    }
    catch {

      // Fall back to a generic failed error
      // for any other unexpected errors
      print("Failed to capture tasks: \(error)")
      self.captureError = .failed
    }
  }

  /// Used to add the confirmed captured tasks to the
  /// selected task sheet then clear the task input
  func addConfirmedTasks() -> Void {
    guard let sheet = self.selectedTaskSheet else {
      return
    }

    let confirmed = self.capturedTasks
      .filter { $0.reviewStatus == .confirmed }

    // Add the confirmed tasks
    // to the task sheet
    sheet.addTasks(confirmed)

    self.capturedTasks = []
    self.taskInput = ""
  }

  /// Used to reveal a given task to the user by opening its task
  /// sheet and setting the correct state to it is briefly highlighted
  func revealTask(_ task: TaskModel) -> Void {
    guard let sheet = task.sheet else {
      return
    }

    // Reset the focus so the task is guaranteed
    // to be visible in one of the sheet sections
    self.taskFocus = .all
    self.navSelection = .taskSheet(sheet.id)
    self.revealedTaskId = task.id

    Task {
      try? await Task.sleep(for: .seconds(2))

      // Clear the highlight after a moment, only if the
      // user hasn't since revealed a different task
      if (self.revealedTaskId == task.id) {
        withAnimation {
          self.revealedTaskId = nil
        }
      }
    }
  }
}
