import Foundation

/// The reading payload produced by analyze-palm (§6 of CLAUDE.md).
/// Free and premium share one shape — free is shorter, not structurally different.
struct Reading: Codable, Identifiable, Hashable {
    /// Local identity; server row id when it came from Postgres.
    var id: UUID
    var createdAt: Date
    var tier: Tier
    var content: ReadingContent

    enum Tier: String, Codable {
        case free
        case premium
    }
}

struct ReadingContent: Codable, Hashable {
    var version: Int
    var tier: Reading.Tier
    var summary: String
    var lines: PalmLines
    var timeline: Timeline
    var keyInsights: [String]

    enum CodingKeys: String, CodingKey {
        case version, tier, summary, lines, timeline
        case keyInsights = "key_insights"
    }
}

extension ReadingContent {
    /// Apply the copy style to new API results and previously cached journal entries.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        version = try values.decode(Int.self, forKey: .version)
        tier = try values.decode(Reading.Tier.self, forKey: .tier)
        summary = try values.decode(String.self, forKey: .summary).withoutEmDashes
        lines = try values.decode(PalmLines.self, forKey: .lines)
        for key in [\PalmLines.life, \.head, \.heart, \.fate] {
            lines[keyPath: key].title = lines[keyPath: key].title.withoutEmDashes
            lines[keyPath: key].subtitle = lines[keyPath: key].subtitle.withoutEmDashes
            lines[keyPath: key].body = lines[keyPath: key].body.withoutEmDashes
            lines[keyPath: key].traits = lines[keyPath: key].traits?.map(\.withoutEmDashes)
        }
        timeline = try values.decode(Timeline.self, forKey: .timeline)
        timeline.nearFuture = timeline.nearFuture.withoutEmDashes
        timeline.thisYear = timeline.thisYear?.withoutEmDashes
        timeline.longTerm = timeline.longTerm?.withoutEmDashes
        keyInsights = try values.decode([String].self, forKey: .keyInsights).map(\.withoutEmDashes)
    }
}

private extension String {
    var withoutEmDashes: String {
        replacingOccurrences(of: #"\h*\u2014\h*"#, with: ", ", options: .regularExpression)
    }
}

struct PalmLines: Codable, Hashable {
    var life: PalmLine
    var head: PalmLine
    var heart: PalmLine
    var fate: PalmLine

    var ordered: [(kind: PalmLine.Kind, line: PalmLine)] {
        [(.life, life), (.head, head), (.heart, heart), (.fate, fate)]
    }
}

struct PalmLine: Codable, Hashable {
    var title: String
    var subtitle: String
    var body: String
    var traits: [String]?

    enum Kind: String, CaseIterable, Identifiable {
        case life, head, heart, fate
        var id: String { rawValue }

        /// SF Symbol stand-ins for the comp's medallion illustrations.
        var icon: String {
            switch self {
            case .life: return "hand.raised.fill"
            case .head: return "brain.head.profile"
            case .heart: return "heart.fill"
            case .fate: return "signpost.right"
            }
        }
    }
}

struct Timeline: Codable, Hashable {
    var nearFuture: String
    var thisYear: String?
    var longTerm: String?

    enum CodingKeys: String, CodingKey {
        case nearFuture = "near_future"
        case thisYear = "this_year"
        case longTerm = "long_term"
    }
}

/// Rejection reasons from Gates 1 and 3, mapped to in-character retry copy (§6.2).
enum RejectionReason: String, Codable {
    /// Gate 1 missed on-device. Distinct from `.noHand`, which is the server's verdict:
    /// Gate 1 detects hand *pose*, so it usually fails on framing or light rather than on
    /// there being no hand. Telling someone photographing their own palm that we "see no
    /// hand" contradicts what they are looking at, which reads as broken rather than
    /// helpful — this case exists so that message can be about the fix instead.
    case handNotFound
    case noHand = "no_hand"
    case backOfHand = "back_of_hand"
    case tooDark = "too_dark"
    case tooBlurry = "too_blurry"
    case partial
    case flagged

    /// What went wrong, in one plain clause. Kept separate from `guidance` so the screen
    /// can weight them differently: the cause is flavour, the fix is what the user needs.
    var message: String {
        switch self {
        case .handNotFound:
            return "The glass couldn't quite find your palm."
        case .noHand:
            return "No palm appeared in the glass."
        case .backOfHand:
            return "That is the back of your hand. The lines live on the other side."
        case .tooDark:
            return "The light is too dim for the lines to speak."
        case .tooBlurry:
            return "The vision came through clouded."
        case .partial:
            return "Only part of your palm appeared."
        case .flagged:
            return "The crystal turned away from this image."
        }
    }

    /// The single most useful next action, phrased as an instruction. Every rejection has
    /// one: a rejection screen that only says what failed leaves the user guessing (§9.3a).
    var guidance: String {
        switch self {
        case .handNotFound:
            return "Hold your open hand flat and close to the camera, fingers apart, filling most of the frame."
        case .noHand:
            return "Face your open palm to the camera with your fingers spread."
        case .backOfHand:
            return "Turn your hand over so your palm faces the lens."
        case .tooDark:
            return "Move somewhere brighter and let the light fall on your palm, not behind it."
        case .tooBlurry:
            return "Rest your elbow on something solid, hold still, and take it again."
        case .partial:
            return "Move back a little until your whole hand fits inside the frame."
        case .flagged:
            // Deliberately unspecific: naming the category would make this a probing
            // oracle (§6.2). The guidance still has to be actionable.
            return "Take a clear, well-lit photo of your open palm."
        }
    }
}
