import SwiftUI

struct FloatingTabBar: View {
    @Binding var selection: AppState.Tab
    @Environment(AppState.self) private var appState
    var body: some View {
        HStack(spacing: 0) {
            item(.home, "sparkles", "Home")
            item(.history, "book.closed", "Journal")
            Button { appState.showScanner = true } label: {
                VStack(spacing: 4) {
                    Image(systemName: "viewfinder").font(.title2).foregroundStyle(Theme.background)
                        .frame(width: 54, height: 48).background(Circle().fill(Theme.goldGradient))
                    Text("Scan").font(Typography.caption).foregroundStyle(Theme.primary)
                }.frame(maxWidth: .infinity)
            }.accessibilityLabel("Scan palm")
            Button { appState.showPaywall = true } label: {
                VStack(spacing: 8) {
                    Image(systemName: "star").font(.title3)
                    Text("Pass").font(Typography.caption)
                }.frame(maxWidth: .infinity).frame(minHeight: 54)
            }.foregroundStyle(Theme.textSecondary).accessibilityLabel("Destiny Pass")
            item(.profile, "person.crop.circle", "Profile")
        }
        .buttonStyle(.plain).padding(.horizontal, 12)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .background(Theme.background)
    }
    private func item(_ tab: AppState.Tab, _ symbol: String, _ title: String) -> some View {
        Button { selection = tab } label: {
            VStack(spacing: 8) {
                Image(systemName: symbol).font(.title3)
                Text(title).font(Typography.caption)
            }.frame(maxWidth: .infinity).frame(minHeight: 54)
                .foregroundStyle(selection == tab ? Theme.primary : Theme.textSecondary)
        }.accessibilityLabel(title).accessibilityAddTraits(selection == tab ? .isSelected : [])
    }
}
