import Foundation

/// Describes how long deleted task sheets
/// and tasks are kept in the bin for
enum BinRetention: String, CaseIterable, Identifiable {
  case sevenDays = "sevenDays"
  case thirtyDays = "thirtyDays"
  case ninetyDays = "ninetyDays"

  var id: Self {
    self
  }

  /// Describes the bin
  /// retention title
  var title: String {
    switch self {
      case .sevenDays: "7 Days"
      case .thirtyDays: "30 Days"
      case .ninetyDays: "90 Days"
    }
  }

  /// Describes the number of days
  /// items are kept in the bin for
  var days: Int {
    switch self {
      case .sevenDays: 7
      case .thirtyDays: 30
      case .ninetyDays: 90
    }
  }

  /// Used to calculate the day an item expires
  /// from the date it was moved to the bin
  func expiryDate(from binnedDate: Date) -> Date {
    let calendar = Calendar.current
    let binnedDay = calendar.startOfDay(for: binnedDate)

    return calendar.date(
      byAdding: .day,
      value: self.days,
      to: binnedDay
    ) ?? binnedDay
  }
}
