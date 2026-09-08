import SwiftUI

/// Layout is driven by content and safe areas, never by coordinates in artwork.
struct JournalScreen<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) { content }
                .frame(maxWidth: 560)
                .padding(.horizontal, 24)
                .padding(.top, 18)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity)
        }
        .background(Theme.background.ignoresSafeArea())
        .foregroundStyle(Theme.goldLight)
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct JournalHeader: View {
    let eyebrow: String
    let title: String
    var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(eyebrow.uppercased()).font(Typography.caption).tracking(3).foregroundStyle(Theme.gold)
            Text(title).font(Typography.wordmark).fixedSize(horizontal: false, vertical: true)
            if let subtitle { Text(subtitle).font(Typography.bodyText).foregroundStyle(Theme.goldLight.opacity(0.72)) }
        }
        .accessibilityElement(children: .combine)
    }
}

struct JournalButton: View {
    let title: String
    var icon = "arrow.right"
    var secondary = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title).font(Typography.bodyStrong)
                Spacer(minLength: 8)
                Image(systemName: icon)
            }
            .padding(18)
            .frame(minHeight: 56)
            .foregroundStyle(secondary ? Theme.goldLight : Theme.background)
            .background(secondary ? Theme.panel : Theme.gold, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.gold.opacity(secondary ? 0.25 : 0), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct JournalRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon).font(.system(size: 22, weight: .light)).foregroundStyle(Theme.gold).frame(width: 28)
                VStack(alignment: .leading, spacing: 5) {
                    Text(title).font(Typography.bodyStrong)
                    Text(subtitle).font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.65))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.gold)
            }
            .padding(18).frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

struct JournalBack: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button { dismiss() } label: {
            Label("Back", systemImage: "arrow.left").font(Typography.bodyEmphasis).frame(minHeight: 44)
        }.tint(Theme.gold)
    }
}

/// A resolution-independent celestial seal; ornamental marks never contain controls.
struct PalmSeal: View {
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [Theme.gold.opacity(0.13), .clear], center: .center, startRadius: 0, endRadius: 155))
            Circle().stroke(Theme.gold.opacity(0.3), lineWidth: 1).padding(16)
            Circle().stroke(Theme.gold.opacity(0.15), style: StrokeStyle(lineWidth: 1, dash: [2, 8])).padding(27)
            Ellipse().stroke(Theme.gold.opacity(0.23), lineWidth: 1).frame(width: 150).rotationEffect(.degrees(35)).padding(12)
            Image(systemName: "hand.raised").font(.system(size: 116, weight: .ultraLight)).foregroundStyle(Theme.gold)
            VStack { Image(systemName: "sparkle"); Spacer(); Text("L I F E  ·  H E A R T  ·  M I N D").font(.system(size: 9)) }.padding(36).foregroundStyle(Theme.gold)
        }
        .frame(width: 270, height: 270)
        .accessibilityHidden(true)
    }
}
