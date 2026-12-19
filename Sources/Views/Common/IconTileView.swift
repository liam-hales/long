import LucideSwift
import SwiftUI

/// Used to render an icon
/// on a rounded tile
struct IconTileView: View {

  /// Describes the colour appearances
  /// the tile can be styled with
  enum Appearance {
    case accent
    case muted
    case solid
  }

  private let _appearance: Appearance
  private let _icon: LucideIconName
  private let _size: CGFloat

  private var _contentColour: Color {

    // Return the content colour
    // for the set appearances
    switch self._appearance {
      case .accent: Color.accent
      case .muted: Color.contentSecondary
      case .solid: Color.white
    }
  }

  private var _surfaceColour: Color {

    // Return the surface colour
    // for the set appearances
    switch self._appearance {
      case .accent: Color.surfaceAccent
      case .muted: Color.surfaceMid
      case .solid: Color.accent
    }
  }

  /// Initialises the view with the `icon` to render at the
  /// given `size`, styled using the given `appearance`
  init(
    appearance: Appearance,
    icon: LucideIconName,
    size: CGFloat
  ) {
    self._appearance = appearance
    self._icon = icon
    self._size = size
  }

  var body: some View {
    LucideIcon(
      self._icon,
      size: self._size,
      color: self._contentColour
    )
    .padding(8)
    .background(
      RoundedRectangle(cornerRadius: 10)
        .fill(self._surfaceColour)
    )
  }
}
