import LucideSwift
import SwiftUI

/// Used to render the capture guide which explains to the
/// user how tasks are captured from their text with examples
struct CaptureGuideView: View {

  @Environment(\.dismiss)
  private var _dismiss: DismissAction

  private var _today: Date {
    Calendar.current.startOfDay(for: .now)
  }

  private var _tomorrow: Date? {
    Calendar.current.date(
      byAdding: .day,
      value: 1,
      to: self._today
    )
  }

  private var _friday: Date? {
    Calendar.current.nextDate(
      after: self._today,
      matching: DateComponents(weekday: 6),
      matchingPolicy: .nextTime
    )
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(
          alignment: .leading,
          spacing: 32
        ) {
          Text("Type out what you need to do and let on-device Apple Intelligence create your tasks, along with when each one is due.")
            .foregroundStyle(Color.contentSecondary)
            .font(.serif(16, .regular))
            .lineHeight(.multiple(factor: 1.4))

          CaptureExampleView(
            title: "Several tasks at once",
            message: "Mention a few things in one go and each one becomes its own task.",
            icon: .split,
            text: "I need to call the dentist, renew my passport and get my car cleaned",
            tasks: [
              TaskModel(title: "Call the dentist"),
              TaskModel(title: "Renew my passport"),
              TaskModel(title: "Get my car cleaned"),
            ]
          )

          CaptureExampleView(
            title: "Say when it’s due",
            message: "Type “tomorrow”, “by Friday”, “next week” or “the 10th” and it becomes the due date.",
            icon: .calendarDays,
            text: "Put the bins out tomorrow and send all family gifts by Friday",
            tasks: [
              TaskModel(title: "Put the bins out", dueDate: self._tomorrow),
              TaskModel(title: "Send all family gifts", dueDate: self._friday),
            ]
          )

          CaptureExampleView(
            title: "Details are kept",
            message: "Extra details given for each task are kept.",
            icon: .bookmark,
            text: "Tomorrow return the jacket I bought because it’s too small",
            tasks: [
              TaskModel(title: "Return the jacket I bought because it’s too small", dueDate: self._tomorrow),
            ]
          )

          CaptureExampleView(
            title: "Use lists",
            message: "Type out things to do as a list and each one becomes a task.",
            icon: .listTodo,
            text:
              """
              - Book a dentist appointment
              - Clean the bathroom
              - Get milk and bread from the shop
              """,
            tasks: [
              TaskModel(title: "Book a dentist appointment"),
              TaskModel(title: "Clean the bathroom"),
              TaskModel(title: "Get milk and bread from the shop"),
            ]
          )

          CaptureExampleView(
            title: "Sheet context",
            message: "Capturing understands task sheet context such as its name e.g. “Games to play”.",
            icon: .notebookTabs,
            text: "Uncharted 4 and Big Walk",
            tasks: [
              TaskModel(title: "Play Uncharted 4"),
              TaskModel(title: "Play Big Walk"),
            ]
          )
        }
        .padding(.vertical, 20)
        .containerMargins()
        .frame(maxWidth: .infinity)
      }
      .toolbarTitleDisplayMode(.inline)
      .toolbarTitleAlignment(.center)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(
            role: .close,
            action: {
              self._dismiss()
            },
            label: {
              LucideIcon(.x, size: 22)
            }
          )
        }
        .toolbarAxis(.vertical)
      }
      .navigationTitle("How It Works")
      .navigationSubtitle("Examples of how tasks are captured")
      .background(Color.base)
    }
    .frame(idealWidth: 440)
    .presentationBackground(Color.base)
    .presentationSizing(
      .form.fitted(
        horizontal: true,
        vertical: false
      )
    )
  }
}
