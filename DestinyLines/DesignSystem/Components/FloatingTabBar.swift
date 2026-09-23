import SwiftUI

/// The floating pill tab bar, ported from `components/FloatingTabBar.tsx`: a rounded
/// translucent bar inset from the bottom, with a lime capsule sliding behind the
/// selected item.
struct FloatingTabBar: View {
    @Binding var selection: AppState.Tab

    @Namespace private var indicator

    private struct Item {
        let tab: AppState.Tab
        let icon: String
        let label: String
    }

    private let items: [Item] = [
        Item(tab: .home, icon: "hand.raised.fill", label: "Home"),
        Item(tab: .history, icon: "clock.fill", label: "History"),
        Item(tab: .profile, icon: "person.fill", label: "Profile"),
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.tab) { item in
                Button {
                    guard selection != item.tab else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                        selection = item.tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(item.label)
                            .font(Typography.caption)
                    }
                    .foregroundStyle(selection == item.tab ? Theme.background : Theme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if selection == item.tab {
                            Capsule()
                                .fill(Theme.primary)
                                .matchedGeometryEffect(id: "tab", in: indicator)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.label)
                .accessibilityAddTraits(selection == item.tab ? [.isSelected] : [])
            }
        }
        .padding(6)
        .background {
            Capsule()
                .fill(Theme.card.opacity(0.92))
                .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 1))
                .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
        }
        .padding(.horizontal, 24)
    }
}
