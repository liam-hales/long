import SwiftUI

/// Used to display a calendar modal which
/// allows the user to select a single date
struct DatePickerView: View {
  private let _selectedDate: Date?
  private let _onSelect: (Date) -> Void

  @Environment(\.dismiss)
  private var _dismiss: DismissAction

  @State
  private var _contentHeight: CGFloat = 400

  /// Initialises the view with the `selectedDate` and
  /// the `onSelect` action to run when a date is selected
  init(
    selectedDate: Date?,
    onSelect: @escaping (Date) -> Void
  ) {
    self._selectedDate = selectedDate
    self._onSelect = onSelect
  }

  /// Used to confirm the selected
  /// date and dismiss the view
  private func _onConfirm(_ date: Date) -> Void {
    self._onSelect(date)
    self._dismiss()
  }

  var body: some View {
    CalendarView(
      selectedDate: self._selectedDate,
      onSelect: self._onConfirm
    )
    .fixedSize(
      horizontal: false,
      vertical: true
    )
    .padding(.leading, 8)
    .padding(.trailing, 14)
    .padding(.top, 10)
    .containerMargins()
    .onGeometryChange(
      for: CGFloat.self,
      of: { geometry in
        geometry.size.height
      },
      action: { height in
        self._contentHeight = height
      }
    )
    // Keep the calendar at the top, otherwise it's centred and pushed up when
    // the sheet is floating as its height includes the bottom safe area
    .frame(
      idealWidth: 400,
      minHeight: 0,
      maxHeight: .infinity,
      alignment: .top
    )
    .presentationBackground(Color.base)
    .presentationSizing(
      .form.fitted(
        horizontal: true,
        vertical: false
      )
    )
    .presentationDetents([
      .height(self._contentHeight)
    ])
  }
}
