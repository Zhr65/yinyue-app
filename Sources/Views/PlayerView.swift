import Foundation
import SwiftUI
import UIKit

/// TuneFree 播放页 / 歌词页：大圆角封面 + 白色圆形播放键 + 底部胶囊分段。
@MainActor
struct PlayerView: View {
    @ObservedObject var player: PlayerService
    @ObservedObject var accounts: AccountStore
    @Environment(\.dismiss) private var dismiss
    @State private var panel = 0
    @State private var shareLyric = false

    init(player: PlayerService, accounts: AccountStore) {
        self.player = player
        self.accounts = accounts
    }

    var body: some View {
        ZStack {
            Palette.ink.ignoresSafeArea()
            RadialGradient(
                colors: [player.dominantColor.opacity(0.34), Palette.accent.opacity(0.08), Palette.accent.opacity(0)],
                center: UnitPoint(x: 0.16, y: 0.08), startRadius: 0, endRadius: 440
            ).ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.down").font(.system(size: 24)).foregroundStyle(.white)
                    }.buttonStyle(PlainButtonStyle())
                    Spacer()
                    Text("正在播放").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                    Spacer()
                    Button { shareLyric = true } label: {
                        Image(systemName: "ellipsis").font(.system(size: 20)).foregroundStyle(.white)
                    }.buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, 16).padding(.top, 8)

                if player.current == nil {
                    Spacer()
                    Text("未在播放").foregroundStyle(.secondary)
                    Spacer()
                } else {
                    Spacer(minLength: 16)
                    if panel == 0 {
                        CoverImage(url: player.current!.coverURL, radius: 22, dynamicEffect: player.experimental.dynamicArtwork)
                            .frame(width: 336, height: 336)
                            .shadow(color: .black.opacity(0.45), radius: 26, y: 14)
                    } else if panel == 1 {
                        LyricsView(text: player.lyrics, accent: Palette.accent)
                    } else {
                        queueList
                    }

                    Spacer(minLength: 12)

                    titleBlock
                    if let hint = player.sourceHint {
                        Text(hint).font(TypeRole.caption).foregroundStyle(Palette.accent)
                    }

                    // TuneFree 细进度条 + 时间
                    VStack(spacing: 6) {
                        Slider(value: Binding(
                            get: { player.duration > 0 ? player.position / player.duration : 0 },
                            set: { player.seek($0) }
                        ))
                        .tint(Palette.accent)
                        .padding(.horizontal, 10)
                        HStack {
                            Text(formatTime(player.position)).font(TypeRole.caption).foregroundStyle(.secondary)
                            Spacer()
                            Text(formatTime(player.duration)).font(TypeRole.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 20)

                    HStack {
                        Button { player.toggleShuffle() } label: {
                            Image(systemName: "shuffle").font(.system(size: 18))
                                .foregroundStyle(player.shuffleEnabled ? Palette.accent : .secondary)
                        }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)
                        Button { player.previous() } label: {
                            Image(systemName: "backward.end.fill").font(.system(size: 30)).foregroundStyle(.white)
                        }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)
                        Button { player.togglePlay() } label: {
                            ZStack {
                                if player.loading {
                                    ProgressView().tint(.black)
                                } else {
                                    Image(systemName: player.playing ? "pause.fill" : "play.fill")
                                        .font(.system(size: 32)).foregroundStyle(.black)
                                }
                            }
                            .frame(width: 70, height: 70)
                            .background(.white, in: Circle())
                        }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)
                        Button { player.next() } label: {
                            Image(systemName: "forward.end.fill").font(.system(size: 30)).foregroundStyle(.white)
                        }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)
                        Button { player.cycleRepeat() } label: {
                            Image(systemName: player.repeatOn ? "repeat.one" : "repeat")
                                .font(.system(size: 18))
                                .foregroundStyle(player.repeatOn ? Palette.accent : .secondary)
                        }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)
                    }
                    .padding(.vertical, 12)

                    segmented
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
            }
        }
        .sheet(isPresented: $shareLyric) {
            LyricShareCard(track: player.current, lyric: player.lyrics)
        }
    }

    private func formatTime(_ t: Double) -> String {
        guard t.isFinite, t > 0 else { return "0:00" }
        let m = Int(t) / 60
        let s = Int(t) % 60
        return "\(m):\(s < 10 ? "0" : "")\(s)"
    }

    private var titleBlock: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(player.current?.name ?? "").font(.system(size: 24, weight: .bold)).lineLimit(1)
                }
                HStack(spacing: 6) {
                    Text(player.current?.artists ?? "").font(TypeRole.body).foregroundStyle(.secondary)
                    Text(PlatformPalette.shortTag(player.current?.source ?? ""))
                        .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Color.white.opacity(0.10), in: Capsule())
                }
            }
            Spacer()
            Button { if let t = player.current { player.toggleLike(t) } } label: {
                Image(systemName: (player.current != nil && player.liked.contains(player.current!.key))
                      ? "heart.fill" : "heart")
                    .font(.system(size: 20)).foregroundStyle(Palette.accent)
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.08), in: Circle())
            }.buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 24)
    }

    private var segmented: some View {
        HStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { i in
                Button { panel = i } label: {
                    HStack(spacing: 5) {
                        if i == 0 { Image(systemName: "circle.fill").font(.system(size: 10)) }
                        else if i == 1 { Image(systemName: "quote.bubble").font(.system(size: 11)) }
                        else { Image(systemName: "list.bullet").font(.system(size: 11)) }
                        Text(["封面", "歌词", "队列"][i])
                            .font(.system(size: 12, weight: panel == i ? .semibold : .medium))
                    }
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .foregroundStyle(panel == i ? .white : .secondary)
                    .background(panel == i ? Palette.accent : .clear, in: Capsule())
                }.buttonStyle(PlainButtonStyle())
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.08), in: Capsule())
    }

    private var queueList: some View {
        List {
            ForEach(Array(player.queue.enumerated()), id: \.element.key) { _, t in
                TuneFreeTrackRow(track: t, player: player, queue: player.queue)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        }.listStyle(PlainListStyle())
    }
}

/// TuneFree 歌词：当前行高亮放大，其余渐隐模糊。
@MainActor
struct LyricsView: View {
    let text: String
    let accent: Color
    private let focus = 3

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if text.isEmpty {
                    Text("暂无歌词").foregroundStyle(.secondary)
                } else {
                    ForEach(Array(text.split(separator: "\n").prefix(40).enumerated()), id: \.offset) { i, line in
                        let s = String(line)
                        if s.hasPrefix("[") {
                            let body = s.replacingOccurrences(of: #"^\[[^\]]+\]"#, with: "", options: .regularExpression)
                            Text(body)
                                .font(.system(size: i == focus ? 26 : 22, weight: .bold))
                                .foregroundStyle(.white.opacity(i == focus ? 1.0 : 0.38))
                                .blur(radius: i == focus ? 0 : (abs(i - focus) > 1 ? 2.2 : 1.1))
                                .scaleEffect(i == focus ? 1.02 : 1.0)
                                .animation(.easeInOut(duration: 1.0), value: i == focus)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24).padding(.vertical, 60)
        }
    }
}

@MainActor
struct LyricShareCard: View {
    let track: Track?
    let lyric: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 18) {
            if let t = track {
                CoverImage(url: t.coverURL, radius: 16).frame(width: 220, height: 220)
                Text(t.name).font(.title2.bold())
                Text(t.artists).font(TypeRole.caption).foregroundStyle(.secondary)
            }
            Text(lyric.split(separator: "\n").prefix(4).map {
                $0.replacingOccurrences(of: #"^\[[^\]]+\]"#, with: "", options: .regularExpression)
            }.joined(separator: "\n"))
                .font(TypeRole.body).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.85))
            Button("完成") { dismiss() }.foregroundStyle(Palette.accent)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.ink.ignoresSafeArea())
    }
}
