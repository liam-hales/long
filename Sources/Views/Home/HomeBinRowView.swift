import LucideSwift
import SwiftData
import SwiftUI

/// Used to render the row that opens the bin,
/// shown after the task sheets on the home view
struct HomeBinRowView: View {
  private let _isSelected: Bool

  @Environment(AppSettings.self)
  private var _appSettings: AppSettings

  @Query(filter: #Predicate<TaskSheetModel> { $0.binnedDate != nil })
  private var _taskSheets: [TaskSheetModel]

  // Tasks in a binned task sheet are left out as
  // they're counted as part of the binned sheet
  @Query(
    filter: #Predicate<TaskModel> { task in
      (
        task.sheet?.binnedDate == nil &&
        task.binnedDate != nil
      )
    }
  )
  private var _tasks: [TaskModel]

  /// Initialises the view with
  /// whether it `isSelected`
  init(isSelected: Bool) {
    self._isSelected = isSelected
  }

  var body: some View {
    let days = self._appSettings.binRetention.days
    let count = self._taskSheets.count + self._tasks.count

    HStack(
      alignment: .center,
      spacing: 14
    ) {
      IconTileView(
        appearance: (self._isSelected == true) ? .solid : .muted,
        icon: .trash,
        size: 20
      )

      VStack(
        alignment: .leading,
        spacing: 4
      ) {
        Text("Bin")
          .foregroundStyle(
            (self._isSelected == true)
              ? Color.contentPrimary
              : Color.contentSecondary
          )
          .lineLimit(1)

        Text("Kept for \(days) days")
          .foregroundStyle(Color.contentSecondary)
          .font(.mono(11))
          .lineLimit(1)
      }
      .frame(
        maxWidth: .infinity,
        alignment: .leading
      )

      Text("\(count)")
        .foregroundStyle(Color.contentSecondary)
        .font(.mono(12))
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 4)
    .listRowSeparator(.hidden)
    .listRowInsets(.vertical, 0)
    .listRowBackground(Color.clear)
  }
}
