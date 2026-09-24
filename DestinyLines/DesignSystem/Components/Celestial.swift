import SwiftUI

struct CelestialHeader: View {
    let subtitle: String
    var body: some View {
        HStack(spacing: 10) {
            Image("CelestialMark").resizable().scaledToFit().frame(width: 34, height: 34).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Destiny Lines").font(Typography.subtitle).foregroundStyle(Theme.text)
                Text(subtitle.uppercased()).font(Typography.caption).tracking(1.4).foregroundStyle(Theme.highlight)
            }
            Spacer()
            Image(systemName: "sparkles").foregroundStyle(Theme.primary).accessibilityHidden(true)
        }
        .padding(.vertical, 8)
    }
}

struct CelestialBadge: View {
    let title: String
    var icon = "sparkles"
    var body: some View {
        Label(title, systemImage: icon)
            .font(Typography.caption).foregroundStyle(Theme.primary)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Capsule().fill(Theme.background.opacity(0.8)))
    }
}

/// Decorative artwork; highlighted paths are symbolic, never measurements of a photo.
struct PalmMap: View {
    var selected: PalmLine.Kind? = nil
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Image("CelestialPalm").resizable().scaledToFit()
                if let selected {
                    palmLine(selected)
                        .applying(CGAffineTransform(scaleX: geometry.size.width, y: geometry.size.height))
                        .stroke(Theme.highlight, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .shadow(color: Theme.highlight, radius: 5)
                }
            }
        }
        .aspectRatio(2.0 / 3.0, contentMode: .fit)
        .accessibilityLabel(selected.map { "Symbolic illustration of the \($0.rawValue) line" } ?? "Gold palm illustration")
    }
    private func palmLine(_ kind: PalmLine.Kind) -> Path {
        Path { path in
            switch kind {
            case .heart:
                path.move(to: .init(x: 0.43, y: 0.39))
                path.addCurve(to: .init(x: 0.81, y: 0.50), control1: .init(x: 0.53, y: 0.45), control2: .init(x: 0.68, y: 0.53))
            case .head:
                path.move(to: .init(x: 0.33, y: 0.46))
                path.addQuadCurve(to: .init(x: 0.78, y: 0.59), control: .init(x: 0.58, y: 0.52))
            case .life:
                path.move(to: .init(x: 0.35, y: 0.47))
                path.addCurve(to: .init(x: 0.43, y: 0.73), control1: .init(x: 0.58, y: 0.56), control2: .init(x: 0.59, y: 0.69))
            case .fate:
                path.move(to: .init(x: 0.53, y: 0.73))
                path.addQuadCurve(to: .init(x: 0.56, y: 0.42), control: .init(x: 0.55, y: 0.58))
            }
        }
    }
}

struct CelestialHero: View {
    var body: some View {
        Image("CelestialHero").resizable().scaledToFit()
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .accessibilityHidden(true)
    }
}
