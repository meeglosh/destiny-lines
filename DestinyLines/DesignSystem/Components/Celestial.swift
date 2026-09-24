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

/// A decorative illustration, never a claimed measurement of the user's palm.
struct PalmMap: View {
    var selected: PalmLine.Kind? = nil
    var body: some View {
        GeometryReader { g in
            let sx = g.size.width / 200
            let sy = g.size.height / 280
            ZStack {
                Ellipse().fill(Theme.secondary.opacity(0.22)).blur(radius: 30).padding(25)
                let outline = Path { p in
                    p.move(to: CGPoint(x: 69, y: 257))
                    p.addCurve(to: CGPoint(x: 34, y: 171), control1: CGPoint(x: 45, y: 234), control2: CGPoint(x: 39, y: 204))
                    p.addCurve(to: CGPoint(x: 23, y: 126), control1: CGPoint(x: 11, y: 147), control2: CGPoint(x: 7, y: 123))
                    p.addCurve(to: CGPoint(x: 54, y: 153), control1: CGPoint(x: 32, y: 122), control2: CGPoint(x: 46, y: 142))
                    p.addCurve(to: CGPoint(x: 46, y: 60), control1: CGPoint(x: 50, y: 129), control2: CGPoint(x: 32, y: 64))
                    p.addCurve(to: CGPoint(x: 77, y: 119), control1: CGPoint(x: 59, y: 53), control2: CGPoint(x: 68, y: 89))
                    p.addCurve(to: CGPoint(x: 83, y: 15), control1: CGPoint(x: 72, y: 67), control2: CGPoint(x: 68, y: 15))
                    p.addCurve(to: CGPoint(x: 105, y: 109), control1: CGPoint(x: 102, y: 12), control2: CGPoint(x: 100, y: 80))
                    p.addCurve(to: CGPoint(x: 123, y: 31), control1: CGPoint(x: 111, y: 60), control2: CGPoint(x: 107, y: 31))
                    p.addCurve(to: CGPoint(x: 135, y: 122), control1: CGPoint(x: 142, y: 29), control2: CGPoint(x: 132, y: 87))
                    p.addCurve(to: CGPoint(x: 162, y: 70), control1: CGPoint(x: 145, y: 97), control2: CGPoint(x: 148, y: 68))
                    p.addCurve(to: CGPoint(x: 166, y: 176), control1: CGPoint(x: 187, y: 68), control2: CGPoint(x: 167, y: 156))
                    p.addCurve(to: CGPoint(x: 143, y: 258), control1: CGPoint(x: 164, y: 211), control2: CGPoint(x: 155, y: 241))
                    p.addQuadCurve(to: CGPoint(x: 69, y: 257), control: CGPoint(x: 103, y: 280))
                }.applying(CGAffineTransform(scaleX: sx, y: sy))
                outline.fill(Theme.primary.opacity(0.045))
                outline.stroke(Theme.primary.opacity(0.45), lineWidth: 1)
                ForEach(PalmLine.Kind.allCases) { kind in
                    line(kind).applying(CGAffineTransform(scaleX: sx, y: sy))
                        .stroke(color(kind).opacity(selected == nil || selected == kind ? 1 : 0.18), style: StrokeStyle(lineWidth: selected == kind ? 4 : 2, lineCap: .round))
                        .shadow(color: color(kind).opacity(0.5), radius: 5)
                }
                Image(systemName: "sparkle").foregroundStyle(Theme.primary).position(x: 90*sx, y: 80*sy)
            }
        }
        .aspectRatio(200/280, contentMode: .fit)
        .accessibilityLabel("Illustration of the four traditional palm lines")
    }
    private func color(_ kind: PalmLine.Kind) -> Color {
        switch kind { case .heart: return Theme.highlight; case .head: return Theme.accent; case .life: return Theme.primary; case .fate: return Theme.text }
    }
    private func line(_ kind: PalmLine.Kind) -> Path {
        Path { p in
            switch kind {
            case .heart: p.move(to: .init(x: 59, y: 140)); p.addQuadCurve(to: .init(x: 151, y: 153), control: .init(x: 91, y: 120))
            case .head: p.move(to: .init(x: 56, y: 151)); p.addQuadCurve(to: .init(x: 139, y: 194), control: .init(x: 109, y: 157))
            case .life: p.move(to: .init(x: 60, y: 152)); p.addQuadCurve(to: .init(x: 83, y: 245), control: .init(x: 48, y: 209))
            case .fate: p.move(to: .init(x: 105, y: 257)); p.addQuadCurve(to: .init(x: 111, y: 133), control: .init(x: 108, y: 200))
            }
        }
    }
}
