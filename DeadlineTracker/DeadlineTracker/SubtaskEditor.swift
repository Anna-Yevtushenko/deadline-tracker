import SwiftUI

@MainActor
struct SubtaskEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: DeadlineDetailViewModel
    private let subtask: Subtask?
    @State private var title: String
    @State private var hours: String
    @State private var validationMessage: String?
    @State private var showingDeleteConfirmation = false

    init(viewModel: DeadlineDetailViewModel, subtask: Subtask? = nil) {
        self.viewModel = viewModel
        self.subtask = subtask
        _title = State(initialValue: subtask?.title ?? "")
        _hours = State(initialValue: subtask.map { String($0.estimatedHours) } ?? "")
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    actionRow
                    Text(subtask == nil ? "New subtask" : "Edit subtask")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("subtaskEditorTitle")
                    detailsSection
                    hoursSection
                    if let validationMessage {
                        Label(validationMessage, systemImage: "exclamationmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.overdue)
                            .padding(14)
                            .background(AppTheme.overdue.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                            .accessibilityIdentifier("subtaskValidationMessage")
                    }
                    if subtask != nil {
                        deleteButton
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
        .tint(AppTheme.accent)
        .alert("Delete subtask?", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive, action: delete)
        } message: {
            Text("This subtask will be removed from the deadline.")
        }
    }

    private var actionRow: some View {
        HStack {
            Button("Cancel") { dismiss() }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondary)
                .frame(minHeight: 44)
                .accessibilityIdentifier("subtaskEditorCancel")
            Spacer()
            Button("Save", action: save)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.accent)
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityIdentifier("subtaskEditorSave")
        }
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("DETAILS", icon: "text.alignleft")
            TextField("Subtask title", text: $title)
                .font(.body.weight(.medium))
                .padding(14)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                .accessibilityIdentifier("subtaskTitleField")
        }
    }

    private var hoursSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("ESTIMATED HOURS", icon: "clock")
            HStack(spacing: 12) {
                Image(systemName: "clock")
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 38, height: 38)
                    .background(AppTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))
                    .accessibilityHidden(true)
                TextField("e.g. 2.5", text: $hours)
                    .keyboardType(.decimalPad)
                    .accessibilityLabel("Estimated hours")
                    .accessibilityIdentifier("subtaskHoursField")
                Text("h")
                    .foregroundStyle(AppTheme.secondary)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
            Text("Estimate how much time this step will take.")
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            showingDeleteConfirmation = true
        } label: {
            Label("Delete subtask", systemImage: "trash")
                .foregroundStyle(AppTheme.overdue)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(AppTheme.overdue.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("subtaskEditorDelete")
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func save() {
        do {
            let input = hours.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: ",", with: ".")
            guard let estimatedHours = Double(input) else {
                throw SubtaskValidationError.invalidHours
            }
            if let subtask {
                try viewModel.updateSubtask(id: subtask.id, title: title, estimatedHours: estimatedHours)
            } else {
                try viewModel.addSubtask(title: title, estimatedHours: estimatedHours)
            }
            dismiss()
        } catch {
            validationMessage = error.localizedDescription
        }
    }

    private func delete() {
        guard let subtask else { return }
        do {
            try viewModel.deleteSubtask(id: subtask.id)
            dismiss()
        } catch {
            validationMessage = error.localizedDescription
        }
    }
}
