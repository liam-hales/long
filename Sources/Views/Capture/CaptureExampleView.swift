import LucideSwift
import SwiftUI

/// Used to render a capture example which is
/// shown in the capture guide for the user
struct CaptureExampleView: View {

  @Environment(AppSettings.self)
  private var _appSettings: AppSettings

  private let _title: String
  private let _message: String
  private let _icon: LucideIconName
  private let _text: String
  private let _tasks: [TaskModel]

  /// Initialises the view with a `title`, `message` and `icon` to explain the
  /// example, along with its `text` and captured `tasks`
  init(
    title: String,
    message: String,
    icon: LucideIconName,
    text: String,
    tasks: [TaskModel]
  ) {
    self._title = title
    self._message = message
    self._icon = icon
    self._text = text
    self._tasks = tasks
  }

  var body: some View {
    VStack(
      alignment: .leading,
      spacing: 12
    ) {
      HStack(
        alignment: .top,
        spacing: 12
      ) {
        IconTileView(
          appearance: .accent,
          icon: self._icon,
          size: 18
        )

        VStack(
          alignment: .leading,
          spacing: 4
        ) {
          Text(self._title)
            .font(.serif(16, .semibold))

          Text(self._message)
            .foregroundStyle(Color.contentSecondary)
            .font(.serif(14, .regular))
            .lineHeight(.multiple(factor: 1.4))
        }
      }

      VStack(
        alignment: .leading,
        spacing: 14
      ) {
        VStack(
          alignment: .leading,
          spacing: 6
        ) {
          Text("You type")
            .foregroundStyle(Color.contentSecondary)
            .font(.mono(11))

          Text(self._text)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(
              maxWidth: .infinity,
              alignment: .leading
            )
            .background(
              RoundedRectangle(cornerRadius: 10)
                .fill(Color.surfaceMid)
            )
        }

        HStack(
          alignment: .center,
          spacing: 4
        ) {
          LucideIcon(.cornerDownRight, size: 12)

          Text("Tasks")
            .font(.mono(11))
        }
        .foregroundStyle(Color.contentSecondary)

        ForEach(self._tasks) { task in

          let title = task.title
          let subtitle = task.subtitle(
            dateFormat: self._appSettings.dateFormat
          )

          HStack(
            alignment: .top,
            spacing: 14
          ) {
            ZStack(alignment: .center) {
              RoundedRectangle(cornerRadius: 6)
                .fill(Color.accent)

              LucideIcon(
                .check,
                size: 12,
                strokeWidth: 4
              )
              .foregroundStyle(.white)
              .padding(.top, 1)
            }
            .frame(width: 20, height: 20)

            VStack(
              alignment: .leading,
              spacing: 6
            ) {
              Text(title)

              Text(subtitle)
                .foregroundStyle(Color.contentSecondary)
                .font(.mono(11))
            }
          }
        }
      }
      .listRow()
    }
  }
}
