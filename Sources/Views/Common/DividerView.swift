import SwiftUI

/// Used to render a divider line
/// with a title in the centre
struct DividerView: View {
  private let _title: String

  @Environment(\.displayScale)
  private var _displayScale: CGFloat

  private var _line: some View {
    Rectangle()
      .fill(Color.outline)
      .frame(height: 2 / self._displayScale)
  }

  /// Initialises the view with the
  /// `title` to render in the line
  init(title: String) {
    self._title = title
  }

  var body: some View {
    HStack(
      alignment: .center,
      spacing: 10
    ) {
      self._line

      Text(self._title)
        .foregroundStyle(Color.contentSecondary)
        .font(.mono(11))

      self._line
    }
  }
}
