import LucideSwift
import SwiftUI

/// Used to route the user to the view
/// for the current navigation selections
struct NavRouterView: View {
  private let _sizeClass: UserInterfaceSizeClass?

  @Environment(AppState.self)
  private var _appState: AppState

  /// Initialises the view with
  /// the app `sizeClass`
  init(sizeClass: UserInterfaceSizeClass?) {
    self._sizeClass = sizeClass
  }

  var body: some View {

    @Bindable
    var appState = _appState

    Group {
      // If there is no nav selection then render a default
      // view to let the user know to select something
      if (self._appState.navSelection == nil) {
        NoContentView(
          title: "Nothing selected.",
          message: "You have nothing selected, select a task sheet from the sidebar.",
          icon: .panelLeft
        )
      }

      if let sheet = self._appState.selectedTaskSheet {
        TaskSheetView(sheet: sheet)
      }

      if (self._appState.navSelection == .bin) {
        BinView()
      }
    }
    .navigationBarBackButtonHidden(self._sizeClass == .compact)
    .toolbarTitleDisplayMode(.large)
    .toolbar {

      // Replace the system back button with a
      // custom one when the split view is collapsed
      if (self._sizeClass == .compact) {
        ToolbarItem(placement: .topBarLeading) {
          Button(
            action: {
              self._appState.navSelection = nil
            },
            label: {
              LucideIcon(.arrowLeft, size: 22)
            }
          )
        }
        .toolbarAxis(.vertical)
      }

      if (
        self._sizeClass == .regular &&
        self._appState.navVisibility == .detailOnly
      ) {
        ToolbarItem(placement: .topBarLeading) {
          Button(
            action: {
              self._appState.navVisibility = .doubleColumn
            },
            label: {
              LucideIcon(.panelRightClose, size: 22)
            }
          )
        }
        .toolbarAxis(.vertical)
      }
    }
    .sheet(item: $appState.modalSelection) { modal in
      switch modal {

        case .createTaskSheet:
          TaskSheetFormView { name, tagline, icon in
            self._appState.createTaskSheet(
              name: name,
              tagline: tagline,
              icon: icon
            )
          }

        case .editTaskSheet(let sheet):
          TaskSheetFormView(sheet: sheet)

        case .editTask(let task):
          EditTaskView(task: task)

        case .reviewTasks: ReviewTasksView()
        case .settings: SettingsView()
      }
    }
  }
}
