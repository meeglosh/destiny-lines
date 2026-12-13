import SwiftUI

/// The product name in the interface family beside the flat brass hand mark.
struct Wordmark: View {
    var body: some View {
        HStack(spacing: 8) {
            Image("CelestialMark").resizable().scaledToFit().frame(width: 28, height: 28)
                .accessibilityHidden(true)
            Text("Destiny Lines").font(Typography.subtitle).foregroundStyle(Theme.text)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A tab's page title: the place you are, in the headline face, with an optional line
/// under it saying what the page holds.
struct PageHeader: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Typography.title).foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail).font(Typography.secondary).foregroundStyle(Theme.textSecondary)
                    .lineSpacing(Typography.secondaryLineSpacing)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The signature: a short gold stroke shaped like a palm line. It marks the active tab,
/// the selected line and nothing else.
struct PalmStroke: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.35),
                              control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.2))
        }
    }
}

/// The brass hand on its own, fading into the table at the wrist.
struct HandArtwork: View {
    var body: some View {
        Image("CelestialPalm").resizable().scaledToFit()
            .mask(LinearGradient(stops: [.init(color: .black, location: 0.7), .init(color: .clear, location: 1)],
                                 startPoint: .top, endPoint: .bottom))
            .accessibilityHidden(true)
    }
}

/// Decorative artwork; highlighted paths are symbolic, never measurements of a photo.
struct PalmMap: View {
    var selected: PalmLine.Kind? = nil
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                HandArtwork()
                if let selected {
                    let line = palmLine(selected)
                        .applying(CGAffineTransform(scaleX: geometry.size.width, y: geometry.size.height))
                    // A dark groove under a lamplit line, so it reads on brass.
                    line.stroke(Theme.background.opacity(0.55), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    line.stroke(Theme.text, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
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

/// A row of choices where the current one is marked by the palm stroke beneath it.
struct StrokeSelector<Value: Hashable>: View {
    let options: [(value: Value, label: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button { withAnimation(Theme.ease) { selection = option.value } } label: {
                    VStack(spacing: 6) {
                        Text(option.label).font(Typography.label)
                            .foregroundStyle(isOn ? Theme.text : Theme.textMuted)
                        PalmStroke().stroke(Theme.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: 28, height: 6)
                            .opacity(isOn ? 1 : 0)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.label)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}
