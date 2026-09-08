import SwiftUI

/// A readable, content-sized journal with an overview, timeline, and line details.
struct ReadingView: View {
    let reading: Reading

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    enum Tab: Hashable { case overview, inDepth, lines }
    @State private var tab: Tab = Self.initialTab
    @State private var detailLine: PalmLine.Kind? = Self.initialDetail

    private var isFree: Bool { reading.tier == .free }

    var body: some View {
        JournalScreen {
            HStack {
                JournalBack()
                Spacer()
                Button { appState.navigate(.share(reading)) } label: {
                    Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
                }.accessibilityLabel("Share this reading")
            }
            JournalHeader(eyebrow: reading.createdAt.formatted(date: .abbreviated, time: .omitted), title: "Written in your hands.", subtitle: reading.content.summary)
            ViewThatFits(in: .horizontal) {
                HStack { tabs }
                VStack { tabs }
            }
            switch tab {
            case .overview:
                ForEach(reading.content.lines.ordered, id: \.kind) { entry in
                    JournalRow(icon: entry.kind.icon, title: entry.line.title, subtitle: entry.line.subtitle) { detailLine = entry.kind }
                }
                JournalButton(title: "View Full Reading", icon: "sparkles") {
                    if isFree { appState.showPaywall = true } else { tab = .inDepth }
                }
            case .inDepth: inDepthContent
            case .lines: linesContent
            }
            Text("For entertainment purposes only.").font(Typography.caption).foregroundStyle(Theme.goldLight.opacity(0.55))
        }
        .sheet(item: $detailLine) { kind in
            LineDetailSheet(kind: kind, line: line(for: kind), isFree: isFree) {
                detailLine = nil
                appState.showPaywall = true
            }
        }
    }

    private var tabs: some View {
        Group {
            tabButton(.overview, "OVERVIEW")
            tabButton(.inDepth, "IN-DEPTH")
            tabButton(.lines, "LINES")
        }
    }

    private func tabButton(_ value: Tab, _ title: String) -> some View {
        Button { tab = value } label: {
            Text(title).font(Typography.displaySmall)
                .padding(.horizontal, 16).frame(minHeight: 44)
                .frame(maxWidth: .infinity)
                .foregroundStyle(tab == value ? Theme.background : Theme.goldLight)
                .background(tab == value ? Theme.gold : Theme.panel, in: Capsule())
        }.buttonStyle(.plain).accessibilityAddTraits(tab == value ? .isSelected : [])
    }

    private func line(for kind: PalmLine.Kind) -> PalmLine {
        switch kind {
        case .life:  return reading.content.lines.life
        case .head:  return reading.content.lines.head
        case .heart: return reading.content.lines.heart
        case .fate:  return reading.content.lines.fate
        }
    }

    // MARK: - Tab content

    @ViewBuilder
    private var inDepthContent: some View {
        timelineCard("THE NEAR FUTURE", text: reading.content.timeline.nearFuture, locked: false)
        timelineCard("THIS YEAR", text: reading.content.timeline.thisYear, locked: isFree)
        timelineCard("THE LONG ROAD", text: reading.content.timeline.longTerm, locked: isFree)

        ReadingCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Spacer()
                    Sparkle(size: 10)
                    Text("KEY INSIGHTS")
                        .font(Typography.displaySmall)
                        .kerning(1.5)
                        .foregroundStyle(Theme.gold)
                    Sparkle(size: 10)
                    Spacer()
                }
                ForEach(reading.content.keyInsights, id: \.self) { insight in
                    HStack(alignment: .top, spacing: 8) {
                        Sparkle(size: 9).padding(.top, 5)
                        Text(insight)
                            .font(Typography.bodyText)
                            .foregroundStyle(Theme.goldLight)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var linesContent: some View {
        ForEach(reading.content.lines.ordered, id: \.kind) { entry in
            ReadingCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text(entry.line.title.uppercased())
                        .font(Typography.heading)
                        .foregroundStyle(Theme.gold)
                    Text(entry.line.subtitle)
                        .font(Typography.caption)
                        .foregroundStyle(Theme.goldLight.opacity(0.85))
                    OrnamentDivider()
                    Text(entry.line.body)
                        .font(Typography.bodyText)
                        .foregroundStyle(Theme.goldLight)
                    if let traits = entry.line.traits, !traits.isEmpty {
                        TraitChips(traits: traits)
                    }
                }
            }
        }
    }

    private func timelineCard(_ title: String, text: String?, locked: Bool) -> some View {
        ReadingCard {
            VStack(spacing: 8) {
                Text(title)
                    .font(Typography.displaySmall)
                    .kerning(1.5)
                    .foregroundStyle(Theme.gold)
                if locked || text == nil {
                    LockedTeaser { appState.showPaywall = true }
                } else {
                    Text(text ?? "")
                        .font(Typography.bodyText)
                        .foregroundStyle(Theme.goldLight)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    // MARK: - Debug entry points

    private static var initialTab: Tab {
        #if DEBUG
        switch ProcessInfo.processInfo.environment["DEBUG_ROUTE"] {
        case "reading-indepth": return .inDepth
        case "reading-lines":   return .lines
        default:                return .overview
        }
        #else
        return .overview
        #endif
    }

    private static var initialDetail: PalmLine.Kind? {
        #if DEBUG
        return ProcessInfo.processInfo.environment["DEBUG_ROUTE"] == "reading-detail" ? .life : nil
        #else
        return nil
        #endif
    }
}

/// Simple bordered card for the scrolling reading tabs, styled to sit on the ornate frame.
struct ReadingCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Theme.panel)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(Theme.gold.opacity(0.18), lineWidth: 1)
                    )
            )
    }
}

/// Detail sheet for one line.
struct LineDetailSheet: View {
    let kind: PalmLine.Kind
    let line: PalmLine
    let isFree: Bool
    let onUnlock: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                IconMedallion(systemName: kind.icon, diameter: 84)
                    .padding(.top, 20)

                Text(kind.displayTitle)
                    .font(Typography.title)
                    .foregroundStyle(Theme.goldBevel)

                Text(line.subtitle)
                    .font(Typography.bodyText)
                    .foregroundStyle(Theme.goldLight.opacity(0.85))

                OrnamentDivider().padding(.horizontal, 60)

                ReadingCard {
                    Text(line.body)
                        // Larger than standard body copy: the sheet exists to be read.
                        .font(.custom("AlegreyaSans-Regular", size: 21, relativeTo: .body))
                        .lineSpacing(3)
                        .foregroundStyle(Theme.goldLight)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 18)

                if let traits = line.traits, !traits.isEmpty {
                    TraitChips(traits: traits).padding(.horizontal, 18)
                } else if isFree {
                    Button(action: onUnlock) {
                        Label("Unlock traits with Premium", systemImage: "lock.fill")
                            .font(Typography.bodyEmphasis)
                            .foregroundStyle(Theme.gold)
                    }
                }
            }
            .padding(.bottom, 28)
        }
        .screenBackground()
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

extension PalmLine.Kind {
    var displayTitle: String {
        switch self {
        case .life:  return "LIFE LINE"
        case .head:  return "HEAD LINE"
        case .heart: return "HEART LINE"
        case .fate:  return "FATE LINE"
        }
    }
}

/// Blurred locked teaser routing to the paywall.
struct LockedTeaser: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                Text("The road bends toward brighter seasons, and what you plant in quiet months will flower in full view.")
                    .font(Typography.bodyText)
                    .foregroundStyle(Theme.goldLight)
                    .multilineTextAlignment(.center)
                    .blur(radius: 6)
                    .accessibilityHidden(true)
                VStack(spacing: 6) {
                    Image(systemName: "lock.fill").font(.system(size: 22))
                    Text("Unlock with Premium").font(Typography.bodyEmphasis)
                }
                .foregroundStyle(Theme.gold)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Locked. Unlock with Premium.")
    }
}

struct TraitChips: View {
    let traits: [String]

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(traits, id: \.self) { trait in
                Text(trait)
                    .font(Typography.fine)
                    .foregroundStyle(Theme.goldLight)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(Theme.crimson.opacity(0.7))
                            .overlay(Capsule().strokeBorder(Theme.goldDark, lineWidth: 1))
                    )
            }
        }
    }
}

/// Minimal flow layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.reduce(0) { $0 + $1.height } + CGFloat(max(0, rows.count - 1)) * spacing
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in computeRows(proposal: proposal, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: .unspecified)
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var height: CGFloat = 0
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        let maxWidth = proposal.width ?? .infinity
        var rows: [Row] = []
        var current = Row()
        var x: CGFloat = 0
        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, !current.indices.isEmpty {
                rows.append(current); current = Row(); x = 0
            }
            current.indices.append(index)
            current.height = max(current.height, size.height)
            x += size.width + spacing
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}
