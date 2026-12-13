import SwiftUI

struct FloatingTabBar: View {
    @Binding var selection: AppState.Tab
    @Environment(AppState.self) private var appState
    var body: some View {
        HStack(spacing: 0) {
            item(.home, "house", "Home")
            item(.history, "book.closed", "Journal")
            Button { appState.showScanner = true } label: {
                VStack(spacing: 4) {
                    Image(systemName: "viewfinder").font(.system(size: 20, weight: .medium))
                        .foregroundStyle(Theme.onPrimary)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(Theme.primary))
                    Text("Scan").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                }.frame(maxWidth: .infinity)
            }.accessibilityLabel("Scan palm")
            Button { appState.showPaywall = true } label: {
                label("ticket", "Pass", isOn: false)
            }.accessibilityLabel("Destiny Pass")
            item(.profile, "person", "Profile")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .background(alignment: .top) {
            Theme.background.overlay(alignment: .top) {
                Rectangle().fill(Theme.hairline).frame(height: 1)
            }
            .ignoresSafeArea()
        }
    }
    private func item(_ tab: AppState.Tab, _ symbol: String, _ title: String) -> some View {
        Button { selection = tab } label: {
            label(symbol, title, isOn: selection == tab)
        }.accessibilityLabel(title).accessibilityAddTraits(selection == tab ? .isSelected : [])
    }
    private func label(_ symbol: String, _ title: String, isOn: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 18))
                .frame(height: 24)
            Text(title).font(Typography.caption)
            PalmStroke().stroke(Theme.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: 20, height: 4)
                .opacity(isOn ? 1 : 0)
        }
        .foregroundStyle(isOn ? Theme.text : Theme.textMuted)
        .frame(maxWidth: .infinity, minHeight: 56)
        .contentShape(Rectangle())
    }
}
