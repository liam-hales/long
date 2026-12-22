import LucideSwift
import SwiftUI

/// Used to display the task input the
/// user can use to create tasks
struct TaskInputView: View {
  private let _isFocused: FocusState<Bool>.Binding

  @Environment(AppState.self)
  private var _appState: AppState

  @Environment(AppSettings.self)
  private var _appSettings: AppSettings

  @Environment(\.displayScale)
  private var _displayScale: CGFloat

  @Environment(\.verticalBarEdge)
  private var _verticalBarEdge: Edge.Set

  /// Initialises the view with the `isFocused`
  /// binding used to control the input focus
  init(isFocused: FocusState<Bool>.Binding) {
    self._isFocused = isFocused
  }

  private var _isDisabled: Bool {
    (
      self._appState.isCapturing == true ||
      self._appState.taskInput
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .isEmpty
    )
  }

  /// Used to capture tasks
  /// from the task input
  private func _capture() -> Void {
    let shouldReview = self._appSettings.isReviewEnabled

    // Drop the focus before capturing so it isn't restored
    // when the input is enabled again or the review closes
    self._isFocused.wrappedValue = false

    Task {
      await self._appState.captureTasks(shouldReview: shouldReview)
    }
  }

  var body: some View {

    @Bindable
    var appState = _appState

    VStack(
      alignment: .center,
      spacing: 0
    ) {
      Rectangle()
        .fill(Color.outline)
        .frame(height: 2 / self._displayScale)
        .ignoresSafeArea(edges: .horizontal)
        .allowsHitTesting(false)

      VStack(
        alignment: .center,
        spacing: 12
      ) {
        HStack(
          alignment: .bottom,
          spacing: 8
        ) {
          TextField(
            "New tasks",
            text: $appState.taskInput,
            prompt: Text("Type anything to add tasks")
              .foregroundStyle(Color.contentSecondary),
            axis: .vertical
          )
          .padding(.leading, 8)
          .padding(.vertical, 8)
          .lineLimit(8)
          .submitLabel(.return)
          .focused(self._isFocused)
          .disabled(self._appState.isCapturing)
          .onChange(of: self._appState.taskInput) { oldValue, newValue in

            // Check if the user has just started typing
            // and if so start the capture session
            if (
              oldValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true &&
              newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ) {
              self._appState.startCaptureSession()
            }
          }
          .onChange(of: self._appState.isCaptureActive) { _, isActive in

            // Once capturing finishes only refocus the input if it still
            // has text, meaning the review was dismissed or capturing failed
            if (
              isActive == false &&
              self._appState.taskInput.isEmpty == false
            ) {
              self._isFocused.wrappedValue = true
            }
          }

          Button(
            action: self._capture
          ) {
            if (self._appState.isCapturing == true) {
              LoaderView(size: 22)
                .frame(width: 14, height: 22)
                .foregroundStyle(Color.contentSecondary)
            }

            if (self._appState.isCapturing == false) {
              LucideIcon(.cornerDownLeft, size: 22)
                .frame(width: 14, height: 22)
                .foregroundStyle(
                  (self._isDisabled == true)
                    ? .contentSecondary
                    : .white
                )
            }
          }
          .buttonStyle(.borderedProminent)
          .buttonBorderShape(.roundedRectangle(radius: 10))
          .disabled(self._isDisabled)
          .tint(
            (self._isDisabled == true)
              ? .disabled
              : .accent
          )
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(
          RoundedRectangle(cornerRadius: 14)
            .fill(Color.surfaceHigh)
            .strokeBorder(Color.outline, lineWidth: 1)
        )

        VStack(
          alignment: .center,
          spacing: 0
        ) {
          Text("Uses Apple Intelligence, which can make mistakes.")
            .font(.serif(13, .regular))
            .lineHeight(.multiple(factor: 1.4))
            .foregroundStyle(Color.contentSecondary)
            .multilineTextAlignment(.center)

          Button(
            action: {
              self._appState.modalSelection = .captureGuide
            },
            label: {
              Text("See how it works")
                .font(.serif(13, .regular))
                .lineHeight(.multiple(factor: 1.4))
                .foregroundStyle(Color.accent)
            }
          )
          .buttonStyle(.plain)
        }
        .padding(.horizontal, 6)
      }
      .padding(.top, 16)
      .padding(.bottom, (self._isFocused.wrappedValue == true) ? 16 : 0)
      .padding(self._verticalBarEdge, 8)
      .containerMargins()
    }
    .background(Color.base)
  }
}
