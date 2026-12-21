import LucideSwift
import SwiftUI

/// Used to render a single
/// task row for the task lists
struct TaskRowView: View {

  /// Describes the modes the row can be rendered in,
  /// completed tasks are read only in all of them
  enum Mode {
    case standard
    case editable
    case compact
  }

  private let _mode: Mode
  private let _task: TaskModel
  private let _dateFormat: DateFormat
  private let _isSelected: Bool

  private var _canReschedule: Bool {
    (
      self._mode != .editable &&
      self._task.isCompleted == false
    )
  }

  private var _badgeAppearance: BadgeView.Appearance {
    switch self._task.schedule {
      case .overdue: .error
      case .today: .warning
      case .scheduled: .info
      case .unscheduled: .info
    }
  }

  /// Initialises the view with the `task` to render in the given
  /// `mode`, along with the `dateFormat` and `isSelected`
  init(
    mode: Mode,
    task: TaskModel,
    dateFormat: DateFormat,
    isSelected: Bool = false
  ) {
    self._mode = mode
    self._task = task
    self._dateFormat = dateFormat
    self._isSelected = isSelected
  }

  var body: some View {
    HStack(
      alignment: .top,
      spacing: 14
    ) {
      Button(
        action: {
          self._task.update(
            completedDate: (self._task.isCompleted == true)
              ? nil
              : .now
          )
        },
        label: {
          ZStack(alignment: .center) {
            if (self._task.isCompleted == true) {
              Circle()
                .fill(Color.accent)

              LucideIcon(
                .check,
                size: 12,
                strokeWidth: 4
              )
              .foregroundStyle(.white)
              .padding(.top, 1)
            }

            if (self._task.isCompleted == false) {
              Circle()
                .strokeBorder(Color.outline, lineWidth: 1.5)
            }
          }
          .frame(width: 20, height: 20)
          .contentShape(.circle)
        }
      )
      .buttonStyle(.plain)

      VStack(
        alignment: .leading,
        spacing: 8
      ) {
        let title = self._task.title
        let subtitle = self._task.subtitle(dateFormat: self._dateFormat)

        if (self._task.isCompleted == true) {
          Text(title)
            .strikethrough()
            .foregroundStyle(Color.contentSecondary)

          if (self._mode != .compact) {

            // Render the subtitle only if the
            // mode is not set to `compact`
            Text(subtitle)
              .foregroundStyle(Color.contentSecondary)
              .font(.mono(11))
          }
        }

        if (self._task.isCompleted == false) {
          switch self._mode {
            case .standard:
              Text(title)
                .foregroundStyle(Color.contentPrimary)

              BadgeView(
                appearance: self._badgeAppearance,
                text: subtitle
              )

            case .editable:
              TaskEditorView(
                task: self._task,
                dateFormat: self._dateFormat
              )

            case .compact:
              Text(title)
                .foregroundStyle(Color.contentPrimary)

              if (self._task.schedule == .overdue) {

                // Render the task due date on its
                // own with no "Due" prefix
                if let dueDate = self._task.dueDate {
                  let dateText = dueDate.text(self._dateFormat, includeTime: false)

                  Text(dateText)
                    .foregroundStyle(Color.contentError)
                    .font(.mono(11))
                }
              }
          }
        }
      }
    }
    .listRow(isSelected: self._isSelected)
    .contentShape(.rect)
    .contentShape(
      .contextMenuPreview,
      .rect(cornerRadius: 14)
    )
    .contextMenu {
      Button(
        action: {
          self._task.update(
            completedDate: (self._task.isCompleted == true)
              ? nil
              : .now
          )
        },
        label: {
          Label(
            title: {
              Text(
                (self._task.isCompleted == true)
                  ? "Uncomplete"
                  : "Complete"
              )
            },
            icon: {
              Image(
                lucide: (self._task.isCompleted == true)
                  ? LucideIconName.x
                  : .check,
                size: .init(width: 22, height: 22)
              )
            }
          )
        }
      )
      .tint(.contentPrimary)

      if (self._canReschedule == true) {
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
          },
          label: {
            Label(
              title: {
                Text("Reschedule")
              },
              icon: {
                Image(
                  lucide: .calendarClock,
                  size: .init(width: 22, height: 22)
                )
              }
            )
          }
        )
        .tint(.contentPrimary)
      }

      Button(
        role: .destructive,
        action: {
          self._task.bin()
        },
        label: {
          Label(
            title: {
              Text("Delete")
            },
            icon: {
              Image(
                lucide: .trash,
                size: .init(width: 22, height: 22)
              )
            }
          )
        }
      )
      .tint(.red)
    }
  }
}
