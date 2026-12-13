import SwiftUI

/// A raised surface: one step up the ramp with a hairline. Depth on dark comes from the
/// surface step, never from a glow.
struct AppCard<Content: View>: View {
    var padding: CGFloat = Theme.cardPadding
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Theme.cardRadius).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).strokeBorder(Theme.hairline, lineWidth: 1))
    }
}

/// Older name for `AppCard`; the glass treatment is gone.
typealias GlassCard = AppCard

/// A small section heading in sentence case, sitting closer to its content than to the
/// section above.
struct SectionTitle: View {
    let title: String
    var trailing: (label: String, action: () -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(Typography.subtitle).foregroundStyle(Theme.text)
            Spacer()
            if let trailing {
                Button(trailing.label, action: trailing.action)
                    .font(Typography.secondary).foregroundStyle(Theme.textSecondary)
            }
        }
        .accessibilityAddTraits(.isHeader)
    }
}

/// One row in a grouped list: fixed icon column, title, optional detail, chevron.
struct ListRow: View {
    var icon: String? = nil
    let title: String
    var detail: String? = nil
    var showsChevron = true
    var titleColor: Color = Theme.text

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 24)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Typography.body).foregroundStyle(titleColor)
                if let detail {
                    Text(detail).font(Typography.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 8)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.textMuted)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

/// Rows grouped in one card. Put a `RowDivider` between rows.
struct RowGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(RoundedRectangle(cornerRadius: Theme.cardRadius).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: Theme.cardRadius).strokeBorder(Theme.hairline, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius))
    }
}

/// A list row's pressed state: one surface step up, no movement.
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Theme.raised : Color.clear)
            .animation(Theme.ease, value: configuration.isPressed)
    }
}

/// An inset hairline aligned with row titles that follow a 24pt icon column.
struct RowDivider: View {
    var inset: CGFloat = 52
    var body: some View {
        Rectangle().fill(Theme.hairline).frame(height: 1).padding(.leading, inset)
    }
}

extension View {
    /// DEBUG only: `DEBUG_SCROLL_ANCHOR=bottom|center` opens a scroll view at that point,
    /// so screenshots can check the lower half of long screens.
    func debugScrollAnchor() -> some View {
        #if DEBUG
        let anchor: UnitPoint? = switch ProcessInfo.processInfo.environment["DEBUG_SCROLL_ANCHOR"] {
        case "bottom": .bottom
        case "center": .center
        default: nil
        }
        return defaultScrollAnchor(anchor)
        #else
        return self
        #endif
    }
}

/// The standard screen backdrop: flat warm near-black.
extension View {
    func appBackground(gradient: Bool = false) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background.ignoresSafeArea())
            .preferredColorScheme(.dark)
    }
}
