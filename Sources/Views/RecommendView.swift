import Foundation
import SwiftUI
import UIKit

/// TuneFree「探索」页（原版 4.3.9 截图结构）：
/// 顶部「红源 / 探索」→「专属精选」横滑大卡（每日推荐 / 为你推荐）→「最近播放」186 封面 →
/// 「此刻想听」玻璃胶囊歌曲行。只保留 Coda 的底部 tab 与登录 Sheet。
@MainActor
struct RecommendView: View {
    @ObservedObject var player: PlayerService
    var onOpenSearch: () -> Void
    @State private var daily: [Track] = []
    @State private var forYou: [Track] = []
    @State private var loading = true
    @State private var showPast = false

    init(player: PlayerService, onOpenSearch: @escaping () -> Void) {
        self.player = player
        self.onOpenSearch = onOpenSearch
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12: return "早上好"
        case 12..<18: return "下午好"
        case 18..<23: return "晚上好"
        default: return "夜深了"
        }
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 26) {
                header
                featuredSection
                if !player.recent.isEmpty { recentSection }
                nowSection
                Spacer(minLength: 170)
            }
            .padding(.top, 8)
        }
        .task { await load() }
        .sheet(isPresented: $showPast) {
            TrackListSheet(title: "往期推荐", subtitle: "每日推荐 · 历史", tracks: daily, player: player)
        }
    }

    // MARK: - 顶部：红源 + 居中探索

    private var header: some View {
        HStack(spacing: 0) {
            HStack(spacing: 7) {
                Circle().fill(Palette.accent).frame(width: 10, height: 10)
                Text("红源").font(.system(size: 17, weight: .semibold))
            }
            .frame(width: 84, alignment: .leading)
            Spacer(minLength: 0)
            Text("探索").font(.system(size: 17, weight: .semibold))
            Spacer(minLength: 0)
            Color.clear.frame(width: 84, height: 1)
        }
        .padding(.horizontal, Palette.S.page)
    }

    // MARK: - 专属精选

    private var featuredSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("专属精选").font(.system(size: 24, weight: .bold))
                Spacer()
                Button { showPast = true } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "clock").font(.system(size: 12, weight: .semibold))
                        Text("往期").font(.system(size: 13, weight: .medium))
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Color.white.opacity(0.11), in: Capsule())
                }.buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, Palette.S.page)
            .zIndex(1)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    heroCard(
                        title: "每日推荐",
                        subtitle: dailyNames,
                        meta: "30 首 · 稳一点",
                        colors: [Color(red: 1.0, green: 0.20, blue: 0.39),
                                 Color(red: 0.64, green: 0.07, blue: 0.20)],
                        icon: "waveform",
                        action: { if let first = daily.first { player.playTrack(first, context: daily) } }
                    )
                    heroCard(
                        title: "为你推荐",
                        subtitle: forYou.isEmpty ? "连接你的黑源账号，发现更多喜欢" : "根据你最近的播放，换一批",
                        meta: "30 首 · 换一批",
                        colors: [Color(red: 0.13, green: 0.42, blue: 0.96),
                                 Color(red: 0.05, green: 0.15, blue: 0.48)],
                        icon: "sparkles",
                        action: {
                            let list = forYou.isEmpty ? daily : forYou
                            if let first = list.first { player.playTrack(first, context: list) }
                        }
                    )
                }
                .padding(.horizontal, Palette.S.page)
            }
        }
    }

    private var dailyNames: String {
        let names = daily.prefix(3).map { $0.name }.joined(separator: "、")
        return names.isEmpty ? "发现好音乐" : "从 \(names) 出发，发现更多喜欢"
    }

    private func heroCard(title: String, subtitle: String, meta: String,
                          colors: [Color], icon: String,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        RadialGradient(
                            colors: [Color.white.opacity(0.18), Color.clear],
                            center: UnitPoint(x: 0.82, y: 0.12), startRadius: 0, endRadius: 220)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        Image(systemName: icon)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(Color.white.opacity(0.20), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        Text("TuneFreeNext").font(.system(size: 13, weight: .semibold))
                        Spacer(minLength: 4)
                        Text("今天 · 周五").font(.system(size: 13)).foregroundStyle(.white.opacity(0.80))
                    }
                    Spacer(minLength: 12)
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(title).font(.system(size: 34, weight: .bold)).lineLimit(1)
                            Text(subtitle).font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.86)).lineLimit(2)
                            Text(meta).font(.system(size: 13)).foregroundStyle(.white.opacity(0.70)).lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "play.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(colors.first ?? Palette.accent)
                            .frame(width: 54, height: 54)
                            .background(.white, in: Circle())
                    }
                }
                .padding(16)
            }
            .frame(width: 300, height: 194)
            .foregroundStyle(.white)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - 最近播放

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近播放")
                .font(.system(size: 24, weight: .bold))
                .padding(.horizontal, Palette.S.page)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(player.recent.prefix(10)) { t in
                        Button { player.playTrack(t, context: player.recent) } label: {
                            VStack(alignment: .leading, spacing: 7) {
                                CoverImage(url: t.coverURL, radius: 12)
                                    .frame(width: 186, height: 186)
                                Text(t.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .lineLimit(1).foregroundStyle(.white)
                                Text(t.artists)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.secondary).lineLimit(1)
                            }
                            .frame(width: 186, alignment: .leading)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, Palette.S.page)
            }
        }
    }

    // MARK: - 此刻想听

    private var nowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("此刻想听")
                .font(.system(size: 24, weight: .bold))
                .padding(.horizontal, Palette.S.page)

            if loading && daily.isEmpty {
                HStack(spacing: 10) {
                    ProgressView().tint(Palette.accent)
                    Text("正在加载推荐…").font(.system(size: 13)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, Palette.S.page)
            } else {
                VStack(spacing: 10) {
                    ForEach(daily.prefix(5)) { t in
                        nowRow(t)
                    }
                }
                .padding(.horizontal, Palette.S.page)
            }
        }
    }

    private func nowRow(_ t: Track) -> some View {
        HStack(spacing: 11) {
            CoverImage(url: t.coverURL, radius: 9).frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(t.name).font(.system(size: 15, weight: .semibold))
                    .lineLimit(1).foregroundStyle(.white)
                Text(t.artists).font(.system(size: 13))
                    .foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            Button { player.playTrack(t, context: daily) } label: {
                Image(systemName: player.current?.key == t.key && player.playing ? "pause.fill" : "play.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.13), in: Circle())
            }.buttonStyle(PlainButtonStyle())
            Button { player.next() } label: {
                Image(systemName: "forward.end.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.13), in: Circle())
            }.buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(player.dominantColor.opacity(0.26))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 0.7)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onTapGesture { player.playTrack(t, context: daily) }
    }

    private func load() async {
        let cookies = player.accounts.cookiesByProvider
        daily = await MusicSources.search("周杰伦", limit: 15, cookies: cookies)
        if daily.isEmpty {
            daily = await MusicSources.search("热门歌曲", limit: 15, cookies: cookies)
        }
        forYou = await MusicSources.search("华语流行", limit: 15, cookies: cookies)
        loading = false
    }
}

/// 通用歌曲列表 Sheet：用于「往期推荐」、播放器更多等轻量二级页。
@MainActor
struct TrackListSheet: View {
    let title: String
    var subtitle: String = ""
    let tracks: [Track]
    @ObservedObject var player: PlayerService
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if !subtitle.isEmpty {
                        Text(subtitle).font(.system(size: 13)).foregroundStyle(.secondary)
                            .padding(.horizontal, Palette.S.page)
                    }
                    if tracks.isEmpty {
                        Text("暂无歌曲").font(.system(size: 14)).foregroundStyle(.secondary)
                            .padding(.horizontal, Palette.S.page)
                    } else {
                        ForEach(tracks) { t in
                            TuneFreeTrackRow(track: t, player: player, queue: tracks)
                        }
                    }
                    Spacer(minLength: 80)
                }
                .padding(.top, 10)
            }
            .background(Palette.ink.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }.foregroundStyle(Palette.accent)
                }
            }
        }
    }
}

/// TuneFree 歌曲行：小圆角封面 + 标题 + 歌手·专辑 + 平台名 + VIP 红标。
@MainActor
struct TuneFreeTrackRow: View {
    let track: Track
    @ObservedObject var player: PlayerService
    let queue: [Track]
    var body: some View {
        Button { player.playTrack(track, context: queue) } label: {
            HStack(spacing: 10) {
                CoverImage(url: track.coverURL, radius: 10).frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.name).font(TypeRole.cardTitle).lineLimit(1).foregroundStyle(.white)
                    Text(track.subtitle).font(TypeRole.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 4)
                Text(PlatformPalette.shortTag(track.source)).font(TypeRole.caption)
                    .foregroundStyle(.secondary)
                if track.fee == 1 {
                    Text("VIP").font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Palette.accent)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Palette.accent.opacity(0.16), in: Capsule())
                }
            }
            .padding(.horizontal, Palette.S.page).padding(.vertical, 6)
            .contentShape(Rectangle())
        }.buttonStyle(PlainButtonStyle())
    }
}
