#if canImport(SwiftUI)
import SwiftUI

/// Restore button that always says something.
///
/// Drop this on the paywall. The behavior that matters is the
/// `.noPurchasesFound` alert — the state a reviewer will almost certainly hit,
/// and the one a naive implementation renders as nothing happening.
public struct RestorePurchasesButton: View {
    @State private var coordinator: RestoreCoordinator
    @State private var showingResult = false

    public init(coordinator: RestoreCoordinator) {
        self._coordinator = State(initialValue: coordinator)
    }

    public var body: some View {
        Button {
            Task {
                await coordinator.restore()
                if coordinator.outcome != .idle {
                    showingResult = true
                }
            }
        } label: {
            if case .inProgress = coordinator.outcome {
                ProgressView()
            } else {
                Text("Restore purchases")
                    .font(.footnote)
            }
        }
        .disabled(coordinator.outcome == .inProgress)
        .alert("Restore purchases", isPresented: $showingResult) {
            Button("OK") { coordinator.reset() }
        } message: {
            Text(coordinator.message)
        }
        .accessibilityLabel("Restore previous purchases")
    }
}
#endif
