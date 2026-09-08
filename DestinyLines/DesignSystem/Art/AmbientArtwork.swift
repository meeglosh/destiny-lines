import SwiftUI

/// Gentle light only: this layer never moves a control, renders text, or takes touches.
/// Bulb coordinates are measured from the supplied PNGs in their original art space.
struct AmbientArtwork: View {
    let asset: String
    var enabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var visible = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    static func supports(_ asset: String) -> Bool {
        ["bg_home", "bg_frame", "btn_primary", "btn_ornate", "nav_active"].contains(asset)
    }

    static func shouldAnimate(asset: String, enabled: Bool, reduceMotion: Bool) -> Bool {
        enabled && supports(asset) && !reduceMotion
    }

    var body: some View {
        Group {
            if Self.shouldAnimate(asset: asset, enabled: enabled, reduceMotion: reduceMotion) {
                TimelineView(.animation(minimumInterval: lowPower ? 1.0 / 8 : 1.0 / 20,
                                        paused: !visible || scenePhase != .active)) { timeline in
                    Canvas { context, size in
                        draw(in: &context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            visible = true
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onDisappear { visible = false }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let isHome = asset == "bg_home"
        let isFrame = asset == "bg_frame"
        let isNav = asset == "nav_active"
        let points = Self.bulbs[asset] ?? []
        let scale = size.width
        let radius = scale * (isHome ? 0.020 : isFrame ? 0.015 : isNav ? 0.045 : 0.021)

        // A broad pool of light around the CTA, with its face excluded so lettering
        // remains crisp and the glow appears to come from behind the painted plate.
        if isHome || asset == "btn_ornate" || asset == "btn_primary" {
            let plate = isHome
                ? CGRect(x: size.width * 0.135, y: size.height * 0.714,
                         width: size.width * 0.72, height: size.height * 0.10)
                : CGRect(x: size.width * 0.045, y: size.height * 0.13,
                         width: size.width * 0.91, height: size.height * 0.73)
            var glowContext = context
            var exterior = Path(CGRect(origin: .zero, size: size).insetBy(dx: -100, dy: -100))
            exterior.addRoundedRect(in: plate, cornerSize: CGSize(width: 12, height: 12))
            glowContext.clip(to: exterior, style: FillStyle(eoFill: true))
            let breath = AmbientLightPhase.breath(at: time)
            halo(in: &glowContext, center: CGPoint(x: plate.midX, y: plate.midY),
                 width: plate.width * 1.22, height: plate.height * 2.3,
                 strength: 0.18 + 0.13 * breath)
        }

        for (index, point) in points.enumerated() {
            let center = CGPoint(x: point.x * size.width, y: point.y * size.height)
            let strength = AmbientLightPhase.bulb(at: time, index: index) * (isFrame ? 0.45 : isNav ? 0.50 : 0.85)
            halo(in: &context, center: center, width: radius * 2, height: radius * 2, strength: strength)
            context.fill(Path(ellipseIn: CGRect(x: center.x - radius * 0.13, y: center.y - radius * 0.13,
                                                width: radius * 0.26, height: radius * 0.26)),
                         with: .color(Theme.goldLight.opacity(strength * 0.5)))
        }

        if isHome {
            // The existing crystal ball receives a breathing core and just five tiny
            // motes, confined to its glass. No particles cross labels or buttons.
            let orb = CGRect(x: size.width * 0.445, y: size.height * 0.874,
                             width: size.width * 0.106, height: size.height * 0.064)
            var glass = context
            glass.clip(to: Path(ellipseIn: orb))
            halo(in: &glass, center: CGPoint(x: orb.midX, y: orb.midY), width: orb.width,
                 height: orb.height, strength: 0.12 + 0.20 * AmbientLightPhase.breath(at: time + 3))
            for index in 0..<5 {
                let phase = time * 0.23 + Double(index) * 2.399
                let center = CGPoint(x: orb.midX + cos(phase) * orb.width * 0.30,
                                     y: orb.midY + sin(phase * 0.8) * orb.height * 0.30)
                halo(in: &glass, center: center, width: max(3, scale * 0.007),
                     height: max(3, scale * 0.007),
                     strength: 0.35 + 0.20 * AmbientLightPhase.breath(at: time + Double(index)))
            }
        }
    }

    private func halo(in context: inout GraphicsContext, center: CGPoint,
                      width: CGFloat, height: CGFloat, strength: Double) {
        var light = context
        light.translateBy(x: center.x, y: center.y)
        light.scaleBy(x: width / 2, y: height / 2)
        light.fill(Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2)),
                   with: .radialGradient(Gradient(stops: [
                    .init(color: Theme.goldLight.opacity(strength), location: 0),
                    .init(color: Theme.glow.opacity(strength * 0.65), location: 0.24),
                    .init(color: Theme.glow.opacity(strength * 0.18), location: 0.60),
                    .init(color: .clear, location: 1)
                   ]), center: .zero, startRadius: 0, endRadius: 1))
    }

    private static func points(_ pairs: [(Double, Double)]) -> [CGPoint] {
        pairs.map { CGPoint(x: $0.0, y: $0.1) }
    }

    private static let bulbs: [String: [CGPoint]] = [
        "bg_home": points([
            (0.435,0.056),(0.564,0.056),(0.368,0.068),(0.631,0.068),(0.302,0.086),(0.695,0.086),
            (0.236,0.103),(0.763,0.103),(0.183,0.118),(0.815,0.118),(0.135,0.141),(0.864,0.141),
            (0.092,0.171),(0.907,0.172),(0.067,0.205),(0.931,0.205),
            (0.499,0.312),(0.379,0.328),(0.617,0.328),(0.311,0.356),(0.685,0.356),
            (0.252,0.401),(0.742,0.401),(0.222,0.455),(0.772,0.455),(0.221,0.510),(0.772,0.510),
            (0.247,0.562),(0.745,0.562),(0.301,0.607),(0.693,0.607),
            (0.173,0.712),(0.241,0.711),(0.325,0.711),(0.410,0.711),(0.499,0.711),(0.585,0.711),
            (0.667,0.711),(0.748,0.711),(0.821,0.713),(0.140,0.734),(0.856,0.734),
            (0.141,0.762),(0.855,0.763),(0.140,0.793),(0.856,0.793),
            (0.173,0.814),(0.241,0.816),(0.324,0.816),(0.410,0.816),(0.499,0.816),
            (0.585,0.816),(0.667,0.816),(0.748,0.816),(0.821,0.814)
        ]),
        "bg_frame": points([
            (0.069,0.084),(0.930,0.084),(0.069,0.966),(0.930,0.966),
            (0.191,0.969),(0.339,0.969),(0.499,0.969),(0.653,0.969),(0.806,0.969)
        ]) + [0.142,0.211,0.273,0.336,0.400,0.463,0.527,0.591,0.657,0.721,0.786,0.852,0.918]
            .flatMap { y in [CGPoint(x: 0.054, y: y), CGPoint(x: 0.945, y: y)] },
        "btn_primary": points([
            (0.081,0.050),(0.924,0.052),(0.042,0.149),(0.961,0.153),(0.020,0.381),(0.983,0.384),
            (0.020,0.592),(0.983,0.596),(0.040,0.830),(0.961,0.833),(0.081,0.931),(0.924,0.931)
        ]),
        "btn_ornate": points([
            (0.071,0.097),(0.161,0.084),(0.271,0.084),(0.385,0.084),(0.502,0.083),
            (0.616,0.084),(0.724,0.083),(0.831,0.083),(0.927,0.098),
            (0.027,0.271),(0.974,0.271),(0.028,0.493),(0.972,0.494),(0.027,0.734),(0.974,0.732),
            (0.070,0.902),(0.161,0.914),(0.271,0.914),(0.384,0.914),(0.501,0.914),
            (0.616,0.913),(0.724,0.914),(0.830,0.915),(0.927,0.899)
        ]),
        "nav_active": points([
            (0.208,0.090),(0.353,0.087),(0.500,0.089),(0.650,0.090),(0.797,0.092),
            (0.072,0.284),(0.920,0.289),(0.072,0.555),(0.922,0.557),(0.075,0.720),(0.922,0.722)
        ])
    ]
}

/// Smooth, bounded intensity curves: independent bulbs never blink on/off together.
enum AmbientLightPhase {
    static func breath(at time: Double) -> Double {
        0.5 + 0.5 * sin(time * 2 * .pi / 7.5)
    }

    static func bulb(at time: Double, index: Int) -> Double {
        let phase = Double(index) * 2.399
        return 0.34 + 0.16 * sin(time * 0.85 + phase)
            + 0.045 * sin(time * 2.1 + phase * 1.7)
    }
}
