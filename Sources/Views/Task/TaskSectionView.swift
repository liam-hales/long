import LucideSwift
import SwiftData
import SwiftUI

/// Used to render a section of tasks
/// with a custom header
struct TaskSectionView: View {
  private let _mode: TaskRowView.Mode
  private let _title: String
  private let _icon: LucideIconName
  private let _headerColour: Color
  private let _tasks: [TaskModel]

  @Environment(AppState.self)
  private var _appState: AppState

  @Environment(AppSettings.self)
  private var _appSettings: AppSettings

  private var _canReveal: Bool {
    self._mode != .editable
  }

  /// Initialises the view with the `tasks` to render in the given
  /// `mode`, under a header with a given `title` and `icon`
  init(
    mode: TaskRowView.Mode,
    title: String,
    icon: LucideIconName,
    tasks: [TaskModel],
    headerColour: Color = .contentSecondary
  ) {
    self._mode = mode
    self._title = title
    self._icon = icon
    self._tasks = tasks
    self._headerColour = headerColour
  }

  /// Initialises the view with the `tasks` to render
  /// in the given `mode` for a given `filter`
  init(
    mode: TaskRowView.Mode,
    filter: TaskFilter,
    tasks: [TaskModel]
  ) {

    // Get the header colour
    // for the given filter
    let headerColour: Color = switch filter {
      case .all: .contentSecondary
      case .overdue: .contentError
      case .today: .contentWarning
      case .scheduled: .contentSecondary
      case .unscheduled: .contentSecondary
      case .completed: .contentSecondary
    }

    self.init(
      mode: mode,
      title: filter.title,
      icon: filter.icon,
      tasks: tasks,
      headerColour: headerColour
    )
  }

  var body: some View {
    SectionView(
      title: self._title,
      icon: self._icon,
      count: self._tasks.count,
      headerColour: self._headerColour
    ) {
      ForEach(self._tasks) { task in
        TaskRowView(
          mode: self._mode,
          task: task,
          dateFormat: self._appSettings.dateFormat,
          isSelected: self._appState.revealedTaskId == task.id
        )
        .accessibilityAddTraits(
          (self._canReveal == true)
            ? .isButton
            : []
        )
        .gesture(
          TapGesture().onEnded {
            self._appState.revealTask(task)
          },
          isEnabled: self._canReveal
        )
      }
    }
  }
}
