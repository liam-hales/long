import SwiftUI

/// Used to render a calendar which allows
/// the user to select a single date
struct CalendarView: UIViewRepresentable {

  /// The coordinator used to handle
  /// the calendar date selection
  final class Coordinator: NSObject, UICalendarSelectionSingleDateDelegate {
    private let _onSelect: (Date) -> Void

    /// Initialises the coordinator with the `onSelect`
    /// action to run when a date is selected
    init(onSelect: @escaping (Date) -> Void) {
      self._onSelect = onSelect
    }

    /// Used to handle the date selection
    /// and provide the selected date
    func dateSelection(
      _: UICalendarSelectionSingleDate,
      didSelectDate dateComponents: DateComponents?
    ) -> Void {
      let calendar = Calendar.current

      guard
        let dateComponents,
        let date = calendar.date(from: dateComponents)
      else {
        return
      }

      self._onSelect(date)
    }
  }

  private let _selectedDate: Date?
  private let _onSelect: (Date) -> Void

  /// Initialises the view with the `selectedDate` and
  /// the `onSelect` action to run when a date is selected
  init(
    selectedDate: Date?,
    onSelect: @escaping (Date) -> Void
  ) {
    self._selectedDate = selectedDate
    self._onSelect = onSelect
  }

  /// Used to create the custom `Coordinator` instance
  /// to communicate changes from the view
  func makeCoordinator() -> Coordinator {
    Coordinator(onSelect: self._onSelect)
  }

  /// Creates the view object and
  /// configures its initial state
  func makeUIView(context: Context) -> UICalendarView {
    let calendar = Calendar.current
    let view = UICalendarView()

    // Get the selected day from
    // the selected date
    let selectedDay = self._selectedDate.map { date in
      calendar.dateComponents(
        [
          .calendar,
          .era,
          .year,
          .month,
          .day,
        ],
        from: date
      )
    }

    let selection = UICalendarSelectionSingleDate(delegate: context.coordinator)
    selection.selectedDate = selectedDay

    view.calendar = calendar
    view.selectionBehavior = selection
    view.fontDesign = .monospaced
    view.tintColor = UIColor(.accent)

    // Let the calendar shrink to fit the space it's
    // given, otherwise it stays at its default width
    view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

    // Open the calendar on the month of the selected
    // date, otherwise it opens on the current month
    if let selectedDay {
      view.visibleDateComponents = selectedDay
    }

    return view
  }

  /// Used to update the view
  /// with new context data
  func updateUIView(_: UICalendarView, context _: Context) -> Void {

    // Nothing to update as the selected date and action
    // are only used when the calendar is created
  }
}
