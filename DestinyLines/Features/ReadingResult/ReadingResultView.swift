import AVFoundation
import SwiftUI

struct ReadingResultView: View {
    let reading: Reading
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @State private var selected: PalmLine.Kind = .life
    @State private var voice = ReadingVoice()
    private var content: ReadingContent { reading.content }
    private var currentLine: PalmLine { content.lines.ordered.first { $0.kind == selected }!.line }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Button { dismiss() } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Close")
                Text("Your reading").font(Typography.subtitle)
                Spacer()
                ShareLink(item: shareText) { Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44) }.accessibilityLabel("Share reading")
            }
            .padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(reading.createdAt.formatted(date: .long, time: .omitted))
                                .font(Typography.secondary).foregroundStyle(Theme.textMuted)
                            Text("Overall reading").font(Typography.title)
                                .accessibilityAddTraits(.isHeader)
                        }
                        Text(content.summary).font(Typography.body).lineSpacing(Typography.bodyLineSpacing)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        SectionTitle(title: "Your palm lines")
                        AppCard(padding: 24) {
                            VStack(spacing: 20) {
                                PalmMap(selected: selected).frame(height: 240)
                                Text("Symbolic illustration, not a scan overlay")
                                    .font(Typography.caption).foregroundStyle(Theme.textMuted)
                                StrokeSelector(options: PalmLine.Kind.allCases.map { ($0, $0.rawValue.capitalized) },
                                               selection: $selected)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(currentLine.title).font(Typography.titleSmall)
                                    Text(currentLine.body).font(Typography.body).lineSpacing(Typography.bodyLineSpacing)
                                        .foregroundStyle(Theme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if let traits = currentLine.traits, !traits.isEmpty {
                                        Text(traits.joined(separator: " · ")).font(Typography.caption).foregroundStyle(Theme.textMuted)
                                            .padding(.top, 4)
                                    }
                                }.frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Button {
                            if voice.isSpeaking || voice.isLoading { voice.stop() }
                            else { voice.play(readingID: reading.id, voice: VoicePreference.selected) }
                        } label: {
                            AppCard(padding: 16) {
                                HStack(spacing: 12) {
                                    Image(systemName: voice.isSpeaking || voice.isLoading ? "stop.fill" : "play.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(Theme.onPrimary).frame(width: 44, height: 44)
                                        .background(Circle().fill(Theme.primary))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(voice.isLoading ? "Preparing your narration" : voice.isSpeaking ? "Stop narration" : "Listen with Destiny Pass").font(Typography.label)
                                        Text("AI voice · \(voice.voiceName ?? VoicePreference.selected.name)").font(Typography.caption).foregroundStyle(Theme.textSecondary)
                                    }
                                    Spacer(minLength: 0)
                                }
                            }
                        }.buttonStyle(PressableButtonStyle())
                        if let message = voice.errorMessage {
                            Text(message).font(Typography.caption).foregroundStyle(Theme.error)
                        }
                        Text("Five new narrations per month with Destiny Pass. Saved replays use no credit. Choose your voice in Profile → Settings.")
                            .font(Typography.caption).foregroundStyle(Theme.textMuted).lineSpacing(2)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(title: "All four lines")
                        ForEach(content.lines.ordered, id: \.kind) { entry in
                            AppCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(entry.line.title).font(Typography.subtitle)
                                        Text(entry.line.subtitle).font(Typography.caption).foregroundStyle(Theme.textMuted)
                                    }
                                    Text(entry.line.body).font(Typography.body).lineSpacing(Typography.bodyLineSpacing)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                        }
                    }

                    if !content.keyInsights.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            SectionTitle(title: "Key insights")
                            ForEach(Array(content.keyInsights.enumerated()), id: \.offset) { index, insight in
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Text("\(index + 1)").font(Typography.label).monospacedDigit()
                                        .foregroundStyle(Theme.textMuted).frame(width: 20, alignment: .leading)
                                    Text(insight).font(Typography.body).lineSpacing(4)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(title: "Looking ahead")
                        timeline("Near future", content.timeline.nearFuture)
                        if let year = content.timeline.thisYear { timeline("This year", year) }
                        if let future = content.timeline.longTerm { timeline("The longer view", future) }
                    }

                    VStack(spacing: 16) {
                        ShareLink(item: shareText) {
                            SecondaryButtonLabel(title: "Share your reading", icon: "square.and.arrow.up")
                        }.buttonStyle(PressableButtonStyle())
                        Text("Saved to your journal. AI-generated for entertainment and reflection; this is not advice or a prediction of real events.")
                            .font(Typography.caption).foregroundStyle(Theme.textMuted).multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
        }.foregroundStyle(Theme.text).debugScrollAnchor().appBackground().navigationBarBackButtonHidden()
        .onDisappear { voice.stop() }
        .onChange(of: voice.needsPremium) { _, needed in if needed { appState.showPaywall = true } }
    }
    private func timeline(_ title: String, _ text: String) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(Typography.subtitle)
                Text(text).font(Typography.body).lineSpacing(Typography.bodyLineSpacing)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
    private var shareText: String {
        "Destiny Lines: My Palm Reading\n\n" + content.summary + "\n\n" +
        content.lines.ordered.map { "\($0.line.title)\n\($0.line.body)" }.joined(separator: "\n\n") +
        "\n\nFor entertainment and reflection only."
    }
}
