import SwiftUI

struct DeadlineCard: View {
    let card: DeadlineCardViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.title).font(.headline).foregroundStyle(.white)
                    if !card.notes.isEmpty {
                        Text(card.notes).font(.subheadline).foregroundStyle(AppTheme.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                UrgencyBadge(urgency: card.urgency)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(card.countdown.caption.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.secondary)
                Text(card.countdown.text)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(card.urgency.color)
                    .contentTransition(.numericText(countsDown: true))
            }
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                Text(card.dueDateText)
            }
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
        .padding(16)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 18, style: .continuous)
                .fill(card.urgency.color)
                .frame(width: 4)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(card.urgency.color.opacity(card.urgency <= .critical ? 0.45 : 0), lineWidth: 1)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(card.accessibilityLabel)
        .accessibilityIdentifier("deadlineCard")
    }
}

private struct UrgencyBadge: View {
    let urgency: DeadlineUrgency

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: urgency.icon)
            Text(urgency.title)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(urgency.color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(urgency.color.opacity(0.14), in: Capsule())
    }
}

extension DeadlineUrgency {
    var color: Color {
        switch self {
        case .overdue: AppTheme.overdue
        case .critical: AppTheme.critical
        case .soon: AppTheme.soon
        case .onTrack: AppTheme.accent
        }
    }

    var icon: String {
        switch self {
        case .overdue: "exclamationmark.triangle.fill"
        case .critical: "flame.fill"
        case .soon: "clock.fill"
        case .onTrack: "checkmark.circle.fill"
        }
    }
}
