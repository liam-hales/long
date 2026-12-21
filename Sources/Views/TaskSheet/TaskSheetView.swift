import LucideSwift
import SwiftData
import SwiftUI

/// Used to display the tasks
/// for a given task sheet
struct TaskSheetView: View {
  private let _sheet: TaskSheetModel

  @Environment(AppState.self)
  private var _appState: AppState

  @Environment(AppSettings.self)
  private var _appSettings: AppSettings

  @Environment(\.hasVerticalBar)
  private var _hasVerticalBar: Bool

  @Environment(\.verticalBarEdge)
  private var _verticalBarEdge: Edge.Set

  /// Used for force the view to rebuild when the
  /// app comes back from the background
  @Environment(\.scenePhase)
  private var _scenePhase: ScenePhase

  @Query
  private var _tasks: [TaskModel]

  @FocusState
  private var _isInputFocused: Bool

  /// Initialises the view with the task
  /// `sheet` to display tasks for
  init(sheet: TaskSheetModel) {
    self._sheet = sheet

    // `#Predicate` used below can only capture plain values
    // So we must extract the sheet ID first before using it
    let sheetId = self._sheet.id

    // Query for all tasks for the sheet that aren't
    // in the bin ordered by ones that are due first
    self.__tasks = Query(
      filter: #Predicate<TaskModel> { task in
        (
          task.sheet?.id == sheetId &&
          task.binnedDate == nil
        )
      },
      sort: \TaskModel.dueDate,
      order: .forward
    )
  }

  /// The subtitle which shows the tagline, or when the sheet
  /// was last active followed by the tasks left to complete
  private var _subtitle: String {
    let lastActive = self._sheet.activityDate.text(self._appSettings.dateFormat)
    let progress = (self._activeTasks.isEmpty == true)
      ? "All done!"
      : "\(self._activeTasks.count) left"

    // Show the tagline if one has been set
    // otheriwse show the last active date
    return (self._sheet.tagline.isEmpty == false)
      ? "\(self._sheet.tagline) • \(progress)"
      : "Last active \(lastActive) • \(progress)"
  }

  private var _activeTasks: [TaskModel] {
    self._tasks.filter { $0.isCompleted == false }
  }

  /// Whether there are no tasks to show
  /// for the current task focus
  private var _isEmpty: Bool {
    self._tasks.filtered(by: self._appState.taskFocus).isEmpty
  }

  var body: some View {

    @Bindable
    var appState = _appState

    ScrollViewReader { proxy in
      List {

        // Group the rows so the vertical bar
        // padding is applied to each of them
        Group {

          // Show the title and subtitle in the `List` only when the veritcal bar
          // is present as the navigation bar behaves differently when it is
          if (self._hasVerticalBar == true) {
            VStack(
              alignment: .leading,
              spacing: 4
            ) {
              HStack(
                alignment: .center,
                spacing: 10
              ) {
                IconTileView(
                  appearance: .accent,
                  icon: self._sheet.icon,
                  size: 24
                )

                Text(self._sheet.name)
                  .font(.serif(28, .semibold))
              }

              Text(self._subtitle)
                .foregroundStyle(Color.contentSecondary)
                .font(.mono(14))
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 10)
            .listRowInsets(.vertical, 0)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
          }

          if (self._appState.taskFocus != .all) {

            // Get the focused tasks using
            // the `taskFocus` state
            let focusedTasks = self._tasks.filtered(by: self._appState.taskFocus)

            if (focusedTasks.isEmpty == false) {
              Section {
                ForEach(focusedTasks) { task in
                  TaskRowView(
                    mode: .editable,
                    task: task,
                    dateFormat: self._appSettings.dateFormat,
                    isSelected: self._appState.revealedTaskId == task.id
                  )
                }
              }
            }
          }

          if (self._appState.taskFocus == .all) {
            let filters = TaskFilter
              .allCases
              .filter { $0 != .all }

            // Section and render the
            // tasks by each filter
            ForEach(filters) { filter in
              let tasks = self._tasks.filtered(by: filter)

              if (tasks.isEmpty == false) {
                TaskSectionView(
                  mode: .editable,
                  filter: filter,
                  tasks: tasks
                )
              }
            }
          }
        }
        .padding(self._verticalBarEdge, 8)
      }
      .task(id: self._appState.revealedTaskId) {

        // This runs when the view appears and
        // whenever the highlighted task changes
        if let taskId = self._appState.revealedTaskId {
          withAnimation {
            proxy.scrollTo(taskId, anchor: .center)
          }
        }
      }
      // Used to render the no content views over the list so
      // they are centred in the visible space rather than a row
      .overlay {
        if (self._isEmpty == true) {
          if (self._appState.taskFocus == .all) {
            NoContentView(
              title: "No tasks.",
              message: "You currently have no tasks to complete, try creating one below.",
              icon: .listCheck
            )
          }

          if (self._appState.taskFocus != .all) {
            let focus = self._appState.taskFocus.title

            NoContentView(
              title: "No tasks.",
              message: "There are no tasks for the \"\(focus)\" focus, try choosing a different one.",
              icon: self._appState.taskFocus.icon
            )
          }
        }
      }
      .scrollDisabled(self._isEmpty == true)
      .gesture(

        // Dismiss the keyboard when the user taps away from the
        // task input or from the task title they are editing
        TapGesture().onEnded {
          self._isInputFocused = false
          self._appState.editingTaskId = nil
        }
      )
    }
    .toolbar(removing: (self._hasVerticalBar == true) ? .title : nil)
    .toolbarTitleDisplayMode((self._hasVerticalBar == true) ? .inline : .large)
    .toolbar {
      TaskSheetToolbar(sheet: self._sheet)

      // Show the custom large title only when there is no vertical
      // bar as the navigation bar behaves differently when it is
      if (self._hasVerticalBar == false) {
        ToolbarItem(placement: .largeTitle) {
          HStack(
            alignment: .center,
            spacing: 10
          ) {
            IconTileView(
              appearance: .accent,
              icon: self._sheet.icon,
              size: 24
            )

            Text(self._sheet.name)
              .font(.serif(28, .semibold))
          }
          .padding(.horizontal, 6)
          .padding(.top, 42)
          .padding(.bottom, -2)
          .frame(
            maxWidth: .infinity,
            alignment: .leading
          )
        }

        ToolbarItem(placement: .largeSubtitle) {
          Text(self._subtitle)
            .foregroundStyle(Color.contentSecondary)
            .font(.mono(14))
            .padding(.horizontal, 6)
            .frame(
              maxWidth: .infinity,
              alignment: .leading
            )
        }
      }
    }
    .safeAreaInset(
      edge: .bottom,
      spacing: 0
    ) {

      // This stack is needed as the text field is squashed
      // when the condition is directly in the inset
      VStack(
        alignment: .center,
        spacing: 0
      ) {
        if (self._appState.editingTaskId == nil) {
          TaskInputView(isFocused: self.$_isInputFocused)
        }
      }
    }
    .alert(
      self._appState.captureError?.title ?? "",
      isPresented: Binding(
        get: {
          self._appState.captureError != nil
        },
        set: { _ in
          self._appState.captureError = nil
        }
      ),
      presenting: self._appState.captureError,
      actions: { _ in
        Button("OK", role: .cancel) {
          self._appState.captureError = nil
        }
      },
      message: { error in
        Text(error.message)
      }
    )
    .listStyle(.plain)
    .navigationTitle(self._sheet.name)
    .navigationSubtitle(self._subtitle)
    .listRowSpacing(10)
    .listSectionSpacing(16)
    .contentMargins(.top, (self._hasVerticalBar == true) ? -20 : 16, for: .scrollContent)
    .contentMargins(.bottom, 16, for: .scrollContent)
    .scrollContentBackground(.hidden)
    .scrollDismissesKeyboard(.interactively)
  }
}
