import LucideSwift
import SwiftUI

/// Used to render a single row for the bin list, with
/// actions to restore the item or permanently delete it
struct BinRowView: View {
  private let _icon: LucideIconName
  private let _title: String
  private let _text: String
  private let _binnedDate: Date
  private let _deleteMessage: String
  private let _onRestore: () -> Void
  private let _onDelete: () -> Void

  @Environment(AppSettings.self)
  private var _appSettings: AppSettings

  @State
  private var _showDeleteConfirmation: Bool = false

  private var _expiryDate: Date {
    self._appSettings.binRetention.expiryDate(from: self._binnedDate)
  }

  private var _expiryColour: Color {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)

    // Extract the number of days
    // left until the item expires
    let days = calendar.dateComponents(
      [.day],
      from: today,
      to: self._expiryDate
    ).day ?? 0

    if (days <= 1) {
      return .contentError
    }

    if (days <= 3) {
      return .contentWarning
    }

    return .contentSecondary
  }

  /// Initialises the view with the
  /// given task `sheet` to render
  init(sheet: TaskSheetModel) {
    let count = sheet.unbinnedTasks.count

    self._icon = sheet.icon
    self._title = sheet.name
    self._text = (count == 1) ? "1 task" : "\(count) tasks"
    self._binnedDate = sheet.binnedDate ?? .now
    self._deleteMessage = "This task sheet and all of its tasks will be permanently deleted."

    self._onRestore = { sheet.restore() }
    self._onDelete = { sheet.delete() }
  }

  /// Initialises the view with
  /// the given `task` to render
  init(task: TaskModel) {
    self._icon = task.sheet?.icon ?? .notebook
    self._title = task.title
    self._text = task.sheet?.name ?? ""
    self._binnedDate = task.binnedDate ?? .now
    self._deleteMessage = "This task will be permanently deleted."

    self._onRestore = { task.restore() }
    self._onDelete = { task.delete() }
  }

  var body: some View {
    let expiryText = Text(self._expiryDate.text(self._appSettings.dateFormat))
      .foregroundStyle(self._expiryColour)

    HStack(
      alignment: .center,
      spacing: 14
    ) {
      IconTileView(
        appearance: .muted,
        icon: self._icon,
        size: 20
      )

      VStack(
        alignment: .leading,
        spacing: 4
      ) {
        Text(self._title)

        Text("\(self._text) • \(expiryText)")
          .foregroundStyle(Color.contentSecondary)
          .font(.mono(11))
          .lineLimit(1)
      }
    }
    .listRow()
    .contentShape(
      .contextMenuPreview,
      .rect(cornerRadius: 14)
    )
    .contextMenu {
      Button(
        action: {
          self._onRestore()
        },
        label: {
          Label(
            title: {
              Text("Restore")
            },
            icon: {
              Image(
                lucide: .rotateCcw,
                size: .init(width: 22, height: 22)
              )
            }
          )
        }
      )
      .tint(.contentPrimary)

      Button(
        role: .destructive,
        action: {
          self._showDeleteConfirmation = true
        },
        label: {
          Label(
            title: {
              Text("Delete Permanently")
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
    .confirmationDialog(
      "Are you sure?",
      isPresented: self.$_showDeleteConfirmation,
      titleVisibility: .visible,
      actions: {
        Button(
          "Delete Permanently",
          role: .destructive,
          action: self._onDelete
        )
      },
      message: {
        Text(self._deleteMessage)
      }
    )
  }
}
