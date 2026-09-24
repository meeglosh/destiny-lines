import AVFoundation
import SwiftUI

@Observable
@MainActor
final class ReadingVoice: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    var isSpeaking = false
    override init() { super.init(); synthesizer.delegate = self }
    func speak(_ text: String) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
        isSpeaking = true
        synthesizer.speak(utterance)
    }
    func stop() { synthesizer.stopSpeaking(at: .immediate); isSpeaking = false }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isSpeaking = false }
    }
}

struct ReadingResultView: View {
    let reading: Reading
    @Environment(\.dismiss) private var dismiss
    @State private var selected: PalmLine.Kind = .heart
    @State private var voice = ReadingVoice()
    private var content: ReadingContent { reading.content }
    private var currentLine: PalmLine { content.lines.ordered.first { $0.kind == selected }!.line }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Close")
                Text("Your reading").font(Typography.subtitle)
                Spacer()
                ShareLink(item: shareText) { Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44) }.accessibilityLabel("Share reading")
            }.padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(spacing: 10) {
                        CelestialBadge(title: "YOUR CELESTIAL PALM BLUEPRINT")
                        Text("A story only\nyour hands can tell").font(Typography.title).multilineTextAlignment(.center)
                        Text(reading.createdAt.formatted(date: .long, time: .omitted))
                            .font(Typography.caption).foregroundStyle(Theme.textSecondary)
                    }.frame(maxWidth: .infinity)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Label("Overall Reading", systemImage: "sparkles").font(Typography.subtitle).foregroundStyle(Theme.primary)
                            Text(content.summary).font(Typography.body).lineSpacing(5)
                        }
                    }
                    GlassCard {
                        VStack(spacing: 16) {
                            Text("Explore your palm lines").font(Typography.subtitle)
                            PalmMap(selected: selected).frame(height: 250)
                            Text("Symbolic illustration · not a scan overlay").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                            Picker("Palm line", selection: $selected) {
                                ForEach(PalmLine.Kind.allCases) { kind in Text(kind.rawValue.capitalized).tag(kind) }
                            }.pickerStyle(.segmented)
                            VStack(alignment: .leading, spacing: 8) {
                                Text(currentLine.title).font(Typography.titleSmall).foregroundStyle(Theme.primary)
                                Text(currentLine.body).font(Typography.body).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                                if let traits = currentLine.traits, !traits.isEmpty {
                                    Text(traits.joined(separator: " · ")).font(Typography.caption).foregroundStyle(Theme.highlight)
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    Button {
                        if voice.isSpeaking { voice.stop() }
                        else { voice.speak(shareText) }
                    } label: {
                        GlassCard(padding: 16) {
                            HStack(spacing: 14) {
                                Image(systemName: voice.isSpeaking ? "stop.fill" : "play.fill")
                                    .foregroundStyle(Theme.background).frame(width: 46, height: 46).background(Circle().fill(Theme.primary))
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(voice.isSpeaking ? "Stop narration" : "Listen to your reading").font(Typography.label)
                                    Text("Spoken on your device").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "waveform").foregroundStyle(Theme.highlight)
                            }
                        }
                    }.buttonStyle(.plain)
                    Text("Major palm lines").font(Typography.titleSmall)
                    ForEach(content.lines.ordered, id: \.kind) { entry in
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Label(entry.line.title, systemImage: entry.kind.icon).font(Typography.subtitle).foregroundStyle(Theme.primary)
                                Text(entry.line.subtitle).font(Typography.caption).foregroundStyle(Theme.highlight)
                                Text(entry.line.body).font(Typography.body).lineSpacing(5)
                            }
                        }
                    }
                    if !content.keyInsights.isEmpty {
                        Text("Your cosmic takeaways").font(Typography.titleSmall)
                        ForEach(Array(content.keyInsights.enumerated()), id: \.offset) { index, insight in
                            HStack(alignment: .top, spacing: 14) {
                                Text(String(format: "%02d", index + 1)).font(Typography.subtitle).foregroundStyle(Theme.primary)
                                Text(insight).font(Typography.body).lineSpacing(4)
                            }
                        }
                    }
                    Text("Possibilities ahead").font(Typography.titleSmall)
                    timeline("Near future", content.timeline.nearFuture)
                    if let year = content.timeline.thisYear { timeline("This year", year) }
                    if let future = content.timeline.longTerm { timeline("The longer view", future) }
                    ShareLink(item: shareText) {
                        Label("Share Your Reading", systemImage: "square.and.arrow.up").font(Typography.button)
                            .foregroundStyle(Theme.background).frame(maxWidth: .infinity).padding(18)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.goldGradient))
                    }
                    Text("Saved to your journal. AI-generated for entertainment and reflection; this is not advice or a prediction of real events.")
                        .font(Typography.caption).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
                }.padding(20)
            }
        }.foregroundStyle(Theme.text).appBackground().navigationBarBackButtonHidden()
        .onDisappear { voice.stop() }
    }
    private func timeline(_ title: String, _ text: String) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label(title, systemImage: "sparkle").font(Typography.subtitle).foregroundStyle(Theme.highlight)
                Text(text).font(Typography.body).lineSpacing(5)
            }
        }
    }
    private var shareText: String {
        "Destiny Lines — My Palm Reading\n\n" + content.summary + "\n\n" +
        content.lines.ordered.map { "\($0.line.title)\n\($0.line.body)" }.joined(separator: "\n\n") +
        "\n\nFor entertainment and reflection only."
    }
}
