import SwiftUI

enum FrequencyKind: CaseIterable, Hashable {
    case daily, weekdays, weekly, monthly, yearly, everyNDays

    var label: String {
        switch self {
        case .daily:       return "Daily"
        case .weekdays:    return "Weekdays"
        case .weekly:      return "Weekly"
        case .monthly:     return "Monthly"
        case .yearly:      return "Yearly"
        case .everyNDays:  return "Every few days"
        }
    }
}

struct FrequencyChips: View {
    @Binding var selection: FrequencyKind

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(FrequencyKind.allCases, id: \.self) { kind in
                Chip(label: kind.label, selected: selection == kind) {
                    selection = kind
                }
                .accessibilityAddTraits(selection == kind ? [.isSelected] : [])
            }
        }
    }
}

private struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(AppFont.body(14, weight: .medium))
                .foregroundStyle(selected ? Color.appBackground : Color.textSecondary)
                .padding(.horizontal, 16)
                .frame(minHeight: 40)
                .background(
                    Capsule().fill(selected ? Color.textPrimary : .clear)
                )
                .overlay(
                    Capsule().stroke(selected ? Color.textPrimary : Color.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

/// A simple left-to-right flow that wraps to the next line when a child
/// wouldn't fit. Spacing is applied between items on the same row and
/// between rows.
private struct FlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = rows(for: subviews, maxWidth: maxWidth)
        let height = rows.reduce(CGFloat(0)) { partial, row in
            partial + row.height + (partial > 0 ? spacing : 0)
        }
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = rows(for: subviews, maxWidth: bounds.width)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for item in row.items {
                let size = subviews[item].sizeThatFits(.unspecified)
                subviews[item].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var items: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows(for subviews: Subviews, maxWidth: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(.unspecified)
            var current = rows[rows.count - 1]
            let addedWidth = current.items.isEmpty ? size.width : current.width + spacing + size.width
            if addedWidth > maxWidth && !current.items.isEmpty {
                rows.append(Row(items: [index], width: size.width, height: size.height))
            } else {
                current.items.append(index)
                current.width = addedWidth
                current.height = max(current.height, size.height)
                rows[rows.count - 1] = current
            }
        }
        return rows
    }
}
