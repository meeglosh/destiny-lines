import SwiftUI

/// A looping light study, not a progress meter or a biometric scan visualization.
struct PalmProcessingArtwork: View {
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var started = Date()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0,
                                paused: !isActive || reduceMotion || scenePhase != .active)) { context in
            let time = isActive && !reduceMotion ? context.date.timeIntervalSince(started) : 0
            GeometryReader { geometry in
                let size = min(geometry.size.width, geometry.size.height)
                let sweep = reduceMotion ? 0.52 : 0.48 + 0.29 * sin(time * 1.15)
                ZStack {
                    Circle().fill(Theme.secondary.opacity(0.18))
                        .frame(width: size * 0.8).blur(radius: 24)
                    Circle().stroke(Theme.primary.opacity(0.15), lineWidth: 1)
                        .frame(width: size * 0.92, height: size * 0.92)
                    Circle().stroke(Theme.primary.opacity(0.08), style: StrokeStyle(lineWidth: 1, dash: [1, 9]))
                        .frame(width: size, height: size)
                    if isActive {
                        Circle().trim(from: 0.05, to: 0.31)
                            .stroke(AngularGradient(colors: [.clear, Theme.primary.opacity(0.8), .clear], center: .center), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: size * 0.92, height: size * 0.92)
                            .rotationEffect(.degrees(time * 24))
                    }
                    PalmMap().frame(height: geometry.size.height * 0.94)
                    if isActive {
                        Ellipse()
                            .stroke(Theme.primary.opacity(0.25), lineWidth: 7).blur(radius: 7)
                            .frame(width: size * 0.70, height: 25)
                            .position(x: geometry.size.width / 2, y: geometry.size.height * sweep)
                        Ellipse().trim(from: 0, to: 0.5)
                            .stroke(LinearGradient(colors: [.clear, Theme.text, Theme.primary, .clear], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: size * 0.70, height: 25)
                            .shadow(color: Theme.primary, radius: 6)
                            .position(x: geometry.size.width / 2, y: geometry.size.height * sweep)
                        ForEach(0..<7) { index in
                            let angle = Double(index) * .pi * 2 / 7 + time * 0.12
                            Circle().fill(Theme.primary.opacity(0.65))
                                .frame(width: index.isMultiple(of: 3) ? 3 : 2)
                                .position(x: geometry.size.width / 2 + cos(angle) * size * 0.46,
                                          y: geometry.size.height / 2 + sin(angle) * size * 0.46)
                        }
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onChange(of: isActive) { _, active in if active { started = .now } }
        .accessibilityHidden(true)
    }
}
