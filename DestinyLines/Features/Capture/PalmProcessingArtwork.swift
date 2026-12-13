import SwiftUI

/// The brass hand inside a thin ring. While a reading is being made, a band of lamplight
/// passes slowly over the palm and an arc travels the ring, so the wait reads as work in
/// progress. It is not a progress meter or a biometric scan visualization.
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
                let sweep = reduceMotion ? 0.52 : 0.48 + 0.26 * sin(time * 1.0)
                ZStack {
                    Circle().stroke(Theme.hairlineStrong, lineWidth: 1)
                        .frame(width: size * 0.92, height: size * 0.92)
                    if isActive {
                        Circle().trim(from: 0, to: 0.18)
                            .stroke(Theme.primary, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                            .frame(width: size * 0.92, height: size * 0.92)
                            .rotationEffect(.degrees(time * 30 - 90))
                    }
                    PalmMap().frame(height: geometry.size.height * 0.9)
                    if isActive {
                        // Lamplight on brass: a soft lighter band, blended onto the hand only.
                        LinearGradient(colors: [.clear, Theme.text.opacity(0.35), .clear],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(width: size * 0.8, height: size * 0.16)
                            .position(x: geometry.size.width / 2, y: geometry.size.height * sweep)
                            .blendMode(.overlay)
                            .mask(PalmMap().frame(height: geometry.size.height * 0.9))
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onChange(of: isActive) { _, active in if active { started = .now } }
        .accessibilityHidden(true)
    }
}
