import Foundation
import SwiftUI
import UIKit

/// TuneFree 播放页（原版 4.3.9 截图结构）：
/// 顶部拖拽条 → 大封面（10 圆角）→ 歌名/歌手 + 喜欢/更多圆钮 → 细进度条 + 时间 →
/// 上一首/播放/下一首 → 音量条 → 评论/歌词/队列三个底部工具。
@MainActor
struct PlayerView: View {
    @ObservedObject var player: PlayerService
    @ObservedObject var accounts: AccountStore
    @Environment(\.dismiss) private var dismiss
    @State private var panel = 0
    @State private var showMore = false

    init(player: PlayerService, accounts: AccountStore) {
        self.player = player
        self.accounts = accounts
    }

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width * 0.71, geo.size.height * 0.34)
            ZStack {
                Palette.ink.ignoresSafeArea()
                RadialGradient(
                    colors: [player.dominantColor.opacity(0.62),
                             Palette.accent.opacity(0.12),
                             Palette.ink],
                    center: UnitPoint(x: 0.5, y: 0.30), startRadius: 0, endRadius: max(geo.size.width, geo.size.height) * 0.78
                ).ignoresSafeArea()

                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color.white.opacity(0.42))
                        .frame(width: 56, height: 4)
                        .padding(.top, 12)
                        .padding(.bottom, 10)

                    if player.current == nil {
                        Spacer()
                        Text("未在播放").font(.system(size: 15)).foregroundStyle(.secondary)
                        Spacer()
                    } else {
                        panelContent(side: side)
                            .frame(maxWidth: .infinity)
                            .frame(height: side + 20)

                        Spacer(minLength: 8)
                        titleBlock
                        if let err = player.errorMessage {
                            HStack(spacing: 7) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 12)).foregroundStyle(Palette.accent)
                                Text(err).font(.system(size: 12)).foregroundStyle(.white).lineLimit(2)
                                Spacer(minLength: 4)
                                Button("重试") { player.retry() }
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.accent)
                            }
                            .padding(.horizontal, 24).padding(.top, 6)
                        }
                        progressBlock
                        controls
                        volumeBlock
                        bottomTools
                    }
                }
                .padding(.bottom, 4)
            }
        }
        .sheet(isPresented: $showMore) {
            PlayerMoreSheet(player: player, panel: $panel)
        }
    }

    @ViewBuilder
    private func panelContent(side: CGFloat) -> some View {
        switch panel {
        case 1:
            LyricsView(text: player.lyrics, accent: Palette.accent, position: player.position)
        case 2:
            queuePanel
        case 3:
            commentsPanel
        default:
            CoverImage(url: player.current?.coverURL ?? "", radius: 10,
                       dynamicEffect: player.experimental.dynamicArtwork)
                .frame(width: side, height: side)
                .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
        }
    }

    private var titleBlock: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                Text(player.current?.name ?? "")
                    .font(.system(size: 26, weight: .bold))
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .foregroundStyle(.white)
                Text(player.current?.artists ?? "")
                    .font(.system(size: 15))
                    .lineLimit(1).foregroundStyle(.white.opacity(0.66))
            }
            Spacer(minLength: 4)
            Button { if let t = player.current { player.toggleLike(t) } } label: {
                Image(systemName: (player.current != nil && player.liked.contains(player.current!.key))
                      ? "heart.fill" : "heart")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.13), in: Circle())
            }.buttonStyle(PlainButtonStyle())
            Button { showMore = true } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.13), in: Circle())
            }.buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 24)
    }

    private var progressBlock: some View {
        VStack(spacing: 7) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.22))
                        .frame(height: 3)
                    Capsule().fill(Color.white)
                        .frame(width: max(0, g.size.width * fraction), height: 3)
                }
                .frame(maxHeight: .infinity, alignment: .center)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let f = min(max(value.location.x / max(g.size.width, 1), 0), 1)
                            player.seek(f)
                        }
                )
            }
            .frame(height: 18)

            HStack {
                Text(formatTime(player.position)).font(.system(size: 12))
                Spacer()
                Text("-\(formatTime(max(player.duration - player.position, 0)))").font(.system(size: 12))
            }
            .foregroundStyle(.white.opacity(0.62))
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
    }

    private var fraction: Double {
        player.duration > 0 ? min(max(player.position / player.duration, 0), 1) : 0
    }

    private var controls: some View {
        HStack(spacing: 0) {
            Button { player.previous() } label: {
                Image(systemName: "backward.end.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 80, height: 80)
            }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)

            Button { player.togglePlay() } label: {
                ZStack {
                    if player.loading {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: player.playing ? "pause.fill" : "play.fill")
                            .font(.system(size: 36, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 80, height: 80)
                .contentShape(Circle())
            }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)

            Button { player.next() } label: {
                Image(systemName: "forward.end.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 80, height: 80)
            }.buttonStyle(PlainButtonStyle()).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 28)
        .padding(.top, 6)
    }

    private var volumeBlock: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.65))
            Slider(value: $player.volume, in: 0...1).tint(.white)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.65))
        }
        .padding(.horizontal, 24)
        .padding(.top, 2)
    }

    private var bottomTools: some View {
        HStack(spacing: 0) {
            toolButton(icon: "bubble.left", panel: 3, label: "评论")
            toolButton(icon: "quote.bubble", panel: 1, label: "歌词")
            toolButton(icon: "list.bullet", panel: 2, label: "播放队列")
        }
        .padding(.horizontal, 40)
        .padding(.top, 8)
    }

    private func toolButton(icon: String, panel target: Int, label: String) -> some View {
        Button {
            panel = (panel == target) ? 0 : target
        } label: {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(panel == target ? Palette.accent : .white.opacity(0.82))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(PlainButtonStyle())
        .frame(maxWidth: .infinity)
        .accessibilityLabel(label)
    }

    private var queuePanel: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(player.queue) { t in
                    TuneFreeTrackRow(track: t, player: player, queue: player.queue)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var commentsPanel: some View {
        VStack(spacing: 12) {
            Image(systemName: "bubble.left")
                .font(.system(size: 34)).foregroundStyle(.white.opacity(0.45))
            Text("暂无评论").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
            Text("当前音源没有返回评论数据").font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func formatTime(_ t: Double) -> String {
        guard t.isFinite, t > 0 else { return "0:00" }
        let m = Int(t) / 60
        let s = Int(t) % 60
        return "\(m):\(s < 10 ? "0" : "")\(s)"
    }
}

/// 播放器「更多」Sheet：把封面/歌词/队列切换集中在这里。
@MainActor
struct PlayerMoreSheet: View {
    @ObservedObject var player: PlayerService
    @Binding var panel: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let t = player.current {
                    Section {
                        HStack(spacing: 12) {
                            CoverImage(url: t.coverURL, radius: 8).frame(width: 54, height: 54)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(t.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                                Text(t.artists).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1)
                                Text(player.qualityLabel).font(.system(size: 11)).foregroundStyle(Palette.accent)
                            }
                        }
                    }
                }
                Section {
                    moreRow(icon: "quote.bubble", title: "歌词") { panel = 1; dismiss() }
                    moreRow(icon: "list.bullet", title: "播放队列") { panel = 2; dismiss() }
                    moreRow(icon: "bubble.left", title: "评论") { panel = 3; dismiss() }
                    moreRow(icon: "square.and.arrow.up", title: "分享歌词") { panel = 1; dismiss() }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.ink.ignoresSafeArea())
            .navigationTitle("更多")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }.foregroundStyle(Palette.accent)
                }
            }
        }
    }

    private func moreRow(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 16)).foregroundStyle(Palette.accent).frame(width: 22)
                Text(title).font(.system(size: 15)).foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12)).foregroundStyle(.secondary)
            }
        }.buttonStyle(PlainButtonStyle())
    }
}

/// TuneFree 歌词：当前行高亮放大，其余渐隐模糊。
@MainActor
struct LyricsView: View {
    let text: String
    let accent: Color
    var position: Double = 0

    /// 解析 LRC 时间轴，返回 (秒, 文本)；无时间戳的行保留原顺序。
    private var lines: [(time: Double, text: String)] {
        var out: [(Double, String)] = []
        for raw in text.split(separator: "\n") {
            let s = String(raw).trimmingCharacters(in: .whitespaces)
            if s.isEmpty { continue }
            if s.hasPrefix("["), let close = s.firstIndex(of: "]") {
                let stamp = String(s[s.index(after: s.startIndex)..<close])
                let parts = stamp.split(separator: ":")
                if parts.count == 2, let m = Double(parts[0]), let sec = Double(parts[1]) {
                    let body = String(s[s.index(after: close)...]).trimmingCharacters(in: .whitespaces)
                    if !body.isEmpty { out.append((m * 60 + sec, body)) }
                    continue
                }
            }
            out.append((-1, s.replacingOccurrences(of: #"^\[[^\]]+\]"#, with: "", options: .regularExpression)))
        }
        return out
    }

    private var focus: Int {
        var idx = 0
        for (i, line) in lines.enumerated() where line.time >= 0 {
            if line.time <= position { idx = i } else { break }
        }
        return idx
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                if lines.isEmpty {
                    Text("暂无歌词").foregroundStyle(.secondary)
                } else {
                    ForEach(Array(lines.prefix(60).enumerated()), id: \.offset) { i, line in
                        Text(line.text)
                            .font(.system(size: i == focus ? 26 : 22, weight: .bold))
                            .foregroundStyle(.white.opacity(i == focus ? 1.0 : 0.38))
                            .blur(radius: i == focus ? 0 : (abs(i - focus) > 1 ? 2.2 : 1.1))
                            .scaleEffect(i == focus ? 1.02 : 1.0)
                            .animation(.easeInOut(duration: 1.0), value: i == focus)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24).padding(.vertical, 30)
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
