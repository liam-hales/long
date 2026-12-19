import LucideSwift
import SwiftData
import SwiftUI

/// Used to display the bin for deleted task sheets and
/// tasks so they can be restored or permanently deleted
struct BinView: View {

  @Environment(AppSettings.self)
  private var _appSettings: AppSettings

  @Environment(\.hasVerticalBar)
  private var _hasVerticalBar: Bool

  @Environment(\.verticalBarEdge)
  private var _verticalBarEdge: Edge.Set

  /// Used to force the view to rebuild when the
  /// app comes back from the background
  @Environment(\.scenePhase)
  private var _scenePhase: ScenePhase

  @State
  private var _showEmptyConfirmation: Bool = false

  @Query(
    filter: #Predicate<TaskSheetModel> { $0.binnedDate != nil },
    sort: \TaskSheetModel.binnedDate,
    order: .reverse
  )
  private var _taskSheets: [TaskSheetModel]

  // Tasks in a binned task sheet are left out as they're
  // shown as part of the sheet and restored with it
  @Query(
    filter: #Predicate<TaskModel> { task in
      (
        task.sheet?.binnedDate == nil &&
        task.binnedDate != nil
      )
    },
    sort: \TaskModel.binnedDate,
    order: .reverse
  )
  private var _tasks: [TaskModel]

  var body: some View {
    let retention = self._appSettings.binRetention
    let subtitle = "Items are kept for \(retention.days) days"

    let itemCount = self._taskSheets.count + self._tasks.count
    let itemText = (itemCount == 1) ? "1 item" : "\(itemCount) items"

    List {

      // Group the rows so the vertical bar
      // padding is applied to each of them
      Group {

        // Show the title and subtitle in the `List` only when the vertical
        // bar is present as the navigation bar behaves differently when it is
        if (self._hasVerticalBar == true) {
          VStack(
            alignment: .leading,
            spacing: 4
          ) {
            HStack(
              alignment: .center,
              spacing: 10
            ) {
              IconTileView(
                appearance: .muted,
                icon: .trash,
                size: 24
              )

              Text("Bin")
                .font(.serif(28, .semibold))
            }

            Text(subtitle)
              .foregroundStyle(Color.contentSecondary)
              .font(.mono(14))
          }
          .padding(.horizontal, 6)
          .padding(.top, 30)
          .padding(.bottom, 10)
          .listRowInsets(.vertical, 0)
          .listRowBackground(Color.clear)
          .listRowSeparator(.hidden)
        }

        if (self._taskSheets.isEmpty == false) {
          SectionView(
            title: "Task Sheets",
            icon: .fileText,
            count: self._taskSheets.count
          ) {
            ForEach(self._taskSheets) { sheet in
              BinRowView(sheet: sheet)
            }
          }
        }

        if (self._tasks.isEmpty == false) {
          SectionView(
            title: "Tasks",
            icon: .listCheck,
            count: self._tasks.count
          ) {
            ForEach(self._tasks) { task in
              BinRowView(task: task)
            }
          }
        }
      }
      .padding(self._verticalBarEdge, 8)
    }
    // Used to render the no content view over the list so
    // it's centred in the visible space rather than a row
    .overlay {
      if (itemCount == 0) {
        NoContentView(
          title: "Bin is empty.",
          message: "Deleted items are kept here for \(retention.days) days, then permanently deleted.",
          icon: .trash
        )
      }
    }
    .scrollDisabled(itemCount == 0)
    .toolbar(removing: (self._hasVerticalBar == true) ? .title : nil)
    .toolbarTitleDisplayMode((self._hasVerticalBar == true) ? .inline : .large)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        let isDisabled = (itemCount == 0)

        Button(
          action: {
            self._showEmptyConfirmation = true
          },
          label: {
            Label(
              title: {
                Text("Empty Bin")
              },
              icon: {
                Image(
                  lucide: .brushCleaning,
                  size: .init(width: 22, height: 22)
                )
              }
            )
          }
        )
        .tint(
          (isDisabled == true)
            ? nil
            : .contentPrimary
        )
        .disabled(isDisabled)
        .confirmationDialog(
          "Empty the bin?",
          isPresented: self.$_showEmptyConfirmation,
          titleVisibility: .visible,
          actions: {
            Button(
              "Empty Bin",
              role: .destructive,
            ) {
              self._taskSheets.forEach { $0.delete() }
              self._tasks.forEach { $0.delete() }
            }
          },
          message: {
            Text("\(itemText) will be permanently deleted.")
          }
        )
      }
      .toolbarAxis(.vertical)

      // Show the custom large title only when there is no vertical
      // bar as the navigation bar behaves differently when it is
      if (self._hasVerticalBar == false) {
        ToolbarItem(placement: .largeTitle) {
          HStack(
            alignment: .center,
            spacing: 10
          ) {
            IconTileView(
              appearance: .muted,
              icon: .trash,
              size: 24
            )

            Text("Bin")
              .font(.serif(28, .semibold))
          }
          .padding(.horizontal, 6)
          .padding(.top, 42)
          .padding(.bottom, -2)
          .frame(
            maxWidth: .infinity,
            alignment: .leading
          )
        }

        ToolbarItem(placement: .largeSubtitle) {
          Text(subtitle)
            .foregroundStyle(Color.contentSecondary)
            .font(.mono(14))
            .padding(.horizontal, 6)
            .frame(
              maxWidth: .infinity,
              alignment: .leading
            )
        }
      }
    }
    .listStyle(.plain)
    .navigationTitle("Bin")
    .navigationSubtitle(subtitle)
    .listRowSpacing(10)
    .listSectionSpacing(16)
    .contentMargins(.top, (self._hasVerticalBar == true) ? -20 : 16, for: .scrollContent)
    .contentMargins(.bottom, 16, for: .scrollContent)
    .scrollContentBackground(.hidden)
  }
}
