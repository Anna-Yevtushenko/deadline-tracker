import SwiftUI

struct DeadlineEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: DeadlineListViewModel
    let deadline: Deadline?
    @State private var title: String
    @State private var notes: String
    @State private var dueDate: Date
    @State private var validationMessage: String?

    init(viewModel: DeadlineListViewModel, deadline: Deadline? = nil) {
        self.viewModel = viewModel
        self.deadline = deadline
        _title = State(initialValue: deadline?.title ?? "")
        _notes = State(initialValue: deadline?.notes ?? "")
        _dueDate = State(initialValue: deadline?.dueDate ?? Date.now.addingTimeInterval(86_400))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        actionRow
                        editorTitle
                        detailsSection
                        dueDateSection
                        validationSection
                        deleteButton
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var actionRow: some View {
        HStack {
            Button("Cancel") { dismiss() }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondary)
            Spacer()
            Button("Save", action: save)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.accent)
        }
        .padding(.vertical, 4)
    }

    private var editorTitle: some View {
        Text(deadline == nil ? "New deadline" : "Edit deadline")
            .font(.system(size: 30, weight: .bold, design: .rounded))
    }

    private var detailsSection: some View {
        EditorSection(title: "DETAILS", icon: "text.alignleft") {
            VStack(spacing: 0) {
                TextField("Deadline title", text: $title)
                    .font(.body.weight(.medium))
                    .padding(14)
                Divider().overlay(AppTheme.secondary.opacity(0.22))
                TextField("Short description (optional)", text: $notes, axis: .vertical)
                    .lineLimit(1...3)
                    .padding(14)
            }
        }
    }

    private var dueDateSection: some View {
        EditorSection(title: "DUE DATE", icon: "calendar") {
            HStack(spacing: 12) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 38, height: 38)
                    .background(AppTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                Text("Due").font(.subheadline.weight(.semibold)).foregroundStyle(AppTheme.secondary)
                Spacer(minLength: 4)
                DatePicker("", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
                    .datePickerStyle(.compact)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
    }

    @ViewBuilder
    private var validationSection: some View {
        if let validationMessage {
            Label(validationMessage, systemImage: "exclamationmark.circle.fill")
                .font(.subheadline)
                .foregroundStyle(.red)
                .padding(14)
                .background(.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        }
    }

    @ViewBuilder
    private var deleteButton: some View {
        if let deadline {
            Button(role: .destructive) { delete(deadline) } label: {
                Label("Delete deadline", systemImage: "trash")
                    .frame(maxWidth: .infinity)
                    .padding(14)
            }
            .background(.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private func save() {
        do {
            if let deadline {
                try viewModel.update(deadline, title: title, notes: notes, dueDate: dueDate)
            } else {
                try viewModel.create(title: title, notes: notes, dueDate: dueDate)
            }
            dismiss()
        } catch {
            validationMessage = error.localizedDescription
        }
    }

    private func delete(_ deadline: Deadline) {
        viewModel.delete(deadline)
        dismiss()
    }
}

private struct EditorSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.secondary)
            content.background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}
