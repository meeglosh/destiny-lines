import SwiftUI

/// A scrollable composition using the supplied carnival frame and component plates.
/// Text participates in layout instead of shrinking into painted screen coordinates.
struct CarnivalPage<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var showsBack = false
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ArtScreen(image: "bg_frame", fit: true) { art in
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    Text(title)
                        .font(Typography.title)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(Theme.goldBevel)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(subtitle).font(Typography.caption)
                            .foregroundStyle(Theme.goldLight)
                            .multilineTextAlignment(.center)
                    }
                    OrnamentDivider()
                }
                .padding(.horizontal, showsBack ? 20 : 0)
                ScrollView {
                    VStack(spacing: 18, content: content)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .padding(.bottom, 16)
                }
                .scrollIndicators(.visible)
            }
            .artFrame(art.rect(0.115, 0.10, 0.77, 0.83), alignment: .top)
            if showsBack {
                BackButton { dismiss() }.artFrame(ArtChrome.backFrame())
            }
        }
    }
}

struct CarnivalSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased()).font(Typography.caption)
                .tracking(1.5).foregroundStyle(Theme.gold)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 6)
            content()
        }
    }
}
