import LucideSwift
import SwiftData
import SwiftUI

/// Used to edit the title and due
/// date of a task within its row
struct TaskEditorView: View {
  private let _task: TaskModel
  private let _dateFormat: DateFormat

  @Environment(AppState.self)
  private var _appState: AppState

  @FocusState
  private var _isFocused: Bool

  @State
  private var _draftTitle: String?

  @State
  private var _isPickingDate: Bool = false

  private var _title: String {
    self._draftTitle ?? self._task.title
  }

  private var _isEditing: Bool {
    self._appState.editingTaskId == self._task.id
  }

  private var _badgeAppearance: BadgeView.Appearance {
    switch self._task.schedule {
      case .overdue: .error
      case .today: .warning
      case .scheduled: .info
      case .unscheduled: .info
    }
  }

  /// Initialises the view with the `task`
  /// to edit, along with the `dateFormat`
  init(
    task: TaskModel,
    dateFormat: DateFormat
  ) {
    self._task = task
    self._dateFormat = dateFormat
  }

  /// Used to save the task title
  /// based on the draft state
  private func _saveTitle() -> Void {

    // If the draft title state has not been
    // set then there is nothing to update
    guard let draftTitle = self._draftTitle else {
      return
    }

    let trimmedTitle = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)

    // Reset the draft title state to avoid
    // issues with what the text field shows
    self._draftTitle = nil

    if (
      trimmedTitle.isEmpty == true ||
      trimmedTitle == self._task.title
    ) {
      return
    }

    // Update the task title
    // only if it has changed
    self._task.update(title: trimmedTitle)
  }

  var body: some View {
    VStack(
      alignment: .leading,
      spacing: 8
    ) {
      TextField(
        "Title",
        text: Binding(
          get: {
            self._title
          },
          set: { newValue in

            // Set the draft title state if
            // the task is being edited
            if (self._isEditing == true) {
              self._draftTitle = newValue
            }
          }
        ),
        prompt: Text("What needs doing?")
          .foregroundStyle(Color.contentSecondary),
        axis: .vertical
      )
      .foregroundStyle(Color.contentPrimary)
      .focused(self.$_isFocused)
      .submitLabel(.done)
      // Only allow touches while editing so a long press
      // on the title still opens the context menu
      .allowsHitTesting(self._isEditing)
      .onDisappear {
        self._saveTitle()

        // Stop editing so the task input shows
        // again when the row is no longer there
        if (self._isEditing == true) {
          self._appState.editingTaskId = nil
        }
      }
      .onChange(of: self._isEditing) { _, isEditing in
        self._isFocused = isEditing

        // Save the title if the task row
        // switches from editing to not
        if (isEditing == false) {
          self._saveTitle()
        }
      }
      .onChange(of: self._isFocused) { _, isFocused in

        // Start editing even if the title
        // is focused without a tap
        if (isFocused == true) {
          self._appState.editingTaskId = self._task.id
          return
        }

        // If the keyboard loses focus,
        // stop editing the current task
        if (self._isEditing == true) {
          self._appState.editingTaskId = nil
        }
      }
      .onChange(of: self._draftTitle) { _, newValue in
        guard let newValue else {
          return
        }

        // Detect when the done key is pressed
        // by checking for a new line
        if (newValue.contains(where: \.isNewline) == true) {

          // Remove the new line from the title
          // and stop editing the current task
          self._draftTitle = newValue.filter { $0.isNewline == false }
          self._appState.editingTaskId = nil
        }
      }

      Menu(
        content: {
          ForEach(TaskReschedule.allCases) { option in
            Button(
              action: {
                self._task.update(dueDate: option.dueDate)
              },
              label: {
                Label(
                  title: {
                    Text(option.title)
                  },
                  icon: {
                    Image(
                      lucide: option.icon,
                      size: .init(width: 22, height: 22)
                    )
                  }
                )
              }
            )
            .tint(.contentPrimary)
          }

          Divider()

          Button(
            action: {
              self._isPickingDate = true
            },
            label: {
              Label(
                title: {
                  Text("Pick a Date")
                },
                icon: {
                  Image(
                    lucide: .calendarDays,
                    size: .init(width: 22, height: 22)
                  )
                }
              )
            }
          )
          .tint(.contentPrimary)
        },
        label: {
          BadgeView(
            appearance: self._badgeAppearance,
            text: self._task.subtitle(dateFormat: self._dateFormat)
          )
        }
      )
      .buttonStyle(.plain)
      .sheet(isPresented: self.$_isPickingDate) {

        // Render the date picker view to
        // allow the user to select a date
        DatePickerView(selectedDate: self._task.dueDate) { date in
          self._task.update(dueDate: date)
        }
      }
    }
    .contentShape(.rect)
    .onTapGesture {

      // This also stops taps while editing from reaching
      // the list, which would close the keyboard
      self._appState.editingTaskId = self._task.id
    }
  }
}
