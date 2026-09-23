import SwiftUI

/// The reading, ported from `app/reading-result.tsx`: a close and share pair in the
/// header, then one emoji-headed glass card per line, and the overall summary.
///
/// The original's share built a plain-text message; `ShareLink` does the same job with
/// the system sheet.
struct ReadingResultView: View {
    let reading: Reading

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    private var content: ReadingContent { reading.content }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(spacing: 16) {
                    section(emoji: "🌿", title: "Life Line", body: content.lines.life.body)
                    section(emoji: "🧠", title: "Head Line", body: content.lines.head.body)
                    section(emoji: "❤️", title: "Heart Line", body: content.lines.heart.body)
                    section(emoji: "✨", title: "Fate Line", body: content.lines.fate.body)
                    section(emoji: "🌟", title: "Overall Reading", body: content.summary)

                    if !content.keyInsights.isEmpty {
                        insights
                    }

                    timeline

                    Text("For entertainment purposes only.")
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, 8)
            }
        }
        .appBackground(gradient: true)
        .navigationBarBackButtonHidden()
    }

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")

            Spacer()

            ShareLink(item: shareText) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.primary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Share reading")
        }
        .padding(.horizontal, 8)
    }

    private func section(emoji: String, title: String, body: String) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text(emoji).font(.system(size: 24))
                    Text(title)
                        .font(Typography.subtitle)
                        .foregroundStyle(Theme.primary)
                }
                Text(body)
                    .font(Typography.body)
                    .lineSpacing(Typography.bodyLineSpacing)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var insights: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.primary)
                    Text("Key Insights")
                        .font(Typography.subtitle)
                        .foregroundStyle(Theme.primary)
                }
                ForEach(Array(content.keyInsights.enumerated()), id: \.offset) { _, insight in
                    HStack(alignment: .top, spacing: 10) {
                        Text("•").foregroundStyle(Theme.highlight)
                        Text(insight)
                            .font(Typography.body)
                            .lineSpacing(Typography.bodyLineSpacing)
                            .foregroundStyle(Theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var timeline: some View {
        let entries: [(String, String?)] = [
            ("Near Future", content.timeline.nearFuture),
            ("This Year", content.timeline.thisYear),
            ("Long Term", content.timeline.longTerm),
        ]
        let present = entries.compactMap { label, text in
            (text?.isEmpty == false) ? (label, text!) : nil
        }

        if !present.isEmpty {
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.system(size: 22))
                            .foregroundStyle(Theme.primary)
                        Text("What's Ahead")
                            .font(Typography.subtitle)
                            .foregroundStyle(Theme.primary)
                    }
                    ForEach(present, id: \.0) { label, text in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(label)
                                .font(Typography.label)
                                .foregroundStyle(Theme.highlight)
                            Text(text)
                                .font(Typography.body)
                                .lineSpacing(Typography.bodyLineSpacing)
                                .foregroundStyle(Theme.text)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    /// The original's share body, with the same emoji headings and ordering.
    private var shareText: String {
        """
        My Palm Reading from Destiny Lines 🔮

        🌿 Life Line
        \(content.lines.life.body)

        🧠 Head Line
        \(content.lines.head.body)

        ❤️ Heart Line
        \(content.lines.heart.body)

        ✨ Fate Line
        \(content.lines.fate.body)

        🌟 Overall Reading
        \(content.summary)
        """
    }
}
