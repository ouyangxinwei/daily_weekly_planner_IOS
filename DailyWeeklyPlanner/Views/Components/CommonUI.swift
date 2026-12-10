import SwiftUI

// Shared UI building blocks (stage 5). Native SwiftUI styling only; no custom design system.

extension Binding where Value == Bool {
    /// `true` while `source` is non-nil; setting `false` clears it.
    init<T>(isPresent source: Binding<T?>) {
        self.init(
            get: { source.wrappedValue != nil },
            set: { if !$0 { source.wrappedValue = nil } }
        )
    }
}

// MARK: - Error alert

private struct ErrorAlertModifier: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        content.alert("Something went wrong", isPresented: Binding(isPresent: $message)) {
            Button("OK") { message = nil }
        } message: {
            Text(LocalizedStringKey(message ?? ""))
        }
        .sensoryFeedback(.error, trigger: message) { _, new in new != nil }
    }
}

// MARK: - Delete confirmation

private struct DeleteConfirmationModifier: ViewModifier {
    @Binding var plan: TaskItem?
    let onConfirm: (TaskItem) -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Delete this plan?",
            isPresented: Binding(isPresent: $plan),
            titleVisibility: .visible,
            presenting: plan
        ) { plan in
            Button("Delete", role: .destructive) { onConfirm(plan) }
                .accessibilityIdentifier("confirmDeleteButton")
            Button("Cancel", role: .cancel) {}
        } message: { plan in
            Text("\"\(plan.title)\" and its completion history will be removed. This cannot be undone.")
        }
    }
}

// MARK: - Success feedback

private struct FeedbackToastModifier: ViewModifier {
    @Binding var message: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let message {
                    Label(LocalizedStringKey(message), systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.regularMaterial, in: Capsule())
                        .padding(.bottom, 16)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        .accessibilityIdentifier("feedbackToast")
                        .task(id: message) {
                            // VoiceOver users do not see the toast; announce it instead.
                            AccessibilityNotification.Announcement(
                                String(localized: String.LocalizationValue(message))
                            ).post()
                            try? await Task.sleep(for: .seconds(reduceMotion ? 3 : 2))
                            withAnimation { self.message = nil }
                        }
                }
            }
            .animation(reduceMotion ? nil : .snappy, value: message)
            .sensoryFeedback(.success, trigger: message) { _, new in new != nil }
    }
}

extension View {
    /// Standard error alert bound to an optional message.
    func errorAlert(_ message: Binding<String?>) -> some View {
        modifier(ErrorAlertModifier(message: message))
    }

    /// Standard destructive confirmation for deleting a plan.
    func deletePlanConfirmation(_ plan: Binding<TaskItem?>, onConfirm: @escaping (TaskItem) -> Void) -> some View {
        modifier(DeleteConfirmationModifier(plan: plan, onConfirm: onConfirm))
    }

    /// Short success message shown at the bottom and dismissed automatically.
    func feedbackToast(_ message: Binding<String?>) -> some View {
        modifier(FeedbackToastModifier(message: message))
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let title: String
    let systemImage: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        ContentUnavailableView {
            Label(LocalizedStringKey(title), systemImage: systemImage)
        } description: {
            Text(LocalizedStringKey(message))
        } actions: {
            if let actionTitle, let action {
                Button(LocalizedStringKey(actionTitle), action: action)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

// MARK: - Small components

/// Capsule label used for plan metadata.
struct MetadataChip: View {
    let text: String
    var isWarning = false

    var body: some View {
        Text(LocalizedStringKey(text))
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.quaternary, in: Capsule())
            .foregroundStyle(isWarning ? Color.red : Color.secondary)
    }
}

/// Confirmation toolbar button that shows progress and blocks repeated taps while submitting.
struct SubmitButton: View {
    let title: String
    let isSubmitting: Bool
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        if isSubmitting {
            ProgressView()
                .accessibilityLabel("Saving")
        } else {
            Button(LocalizedStringKey(title), action: action)
                .disabled(isDisabled)
        }
    }
}
