import Foundation
import SwiftUI
import UIKit

/// TuneFree「发现音乐」页：每日推荐 Hero + 最近播放横滑货架 + 为你推荐歌曲行。
@MainActor
struct RecommendView: View {
    @ObservedObject var player: PlayerService
    var onOpenSearch: () -> Void
    @State private var daily: [Track] = []
    @State private var loading = true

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
            VStack(alignment: .leading, spacing: 24) {
                header
                heroCard
                if !player.recent.isEmpty { recentShelf }
                recommendList
                Spacer(minLength: 160)
            }
            .padding(.top, 10)
        }
        .task { await load() }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("发现音乐").font(TypeRole.display)
                Text("\(greeting)·今天想听点什么").font(TypeRole.meta).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: onOpenSearch) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.09), in: Circle())
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, Palette.S.page)
    }

    /// 每日推荐大卡（暗红渐变 + 白色圆形播放键）。
    private var heroCard: some View {
        let names = daily.prefix(3).map { $0.name }.joined(separator: " · ")
        return Button {
            if let first = daily.first { player.playTrack(first, context: daily) }
            else { onOpenSearch() }
        } label: {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: Palette.Radius.hero, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.42, green: 0.07, blue: 0.16),
                                 Color(red: 0.12, green: 0.05, blue: 0.08)],
                        startPoint: .topTrailing, endPoint: .bottomLeading))
                    .overlay(
                        RadialGradient(
                            colors: [Palette.accent.opacity(0.32), Palette.accent.opacity(0)],
                            center: UnitPoint(x: 0.78, y: 0.25), startRadius: 0, endRadius: 220)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: Palette.Radius.hero, style: .continuous))
                    .frame(height: 196)

                VStack(alignment: .leading, spacing: 9) {
                    Text("每日推荐").font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.white.opacity(0.16), in: Capsule())
                    Text("今天想听点什么").font(.system(size: 24, weight: .bold))
                    Text(names.isEmpty ? "发现好音乐" : names)
                        .font(TypeRole.meta).foregroundStyle(.white.opacity(0.72)).lineLimit(1)
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill").font(.system(size: 17))
                            .foregroundStyle(.black)
                            .frame(width: 36, height: 36)
                            .background(.white, in: Circle())
                        Text("播放").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                    }
                    .padding(.top, 4)
                }
                .padding(18)
            }
            .padding(.horizontal, Palette.S.page)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var recentShelf: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("最近播放").font(TypeRole.sectionTitle)
                Spacer()
                Button {
                    if let first = player.recent.first { player.playTrack(first, context: player.recent) }
                } label: {
                    HStack(spacing: 2) {
                        Text("全部").font(TypeRole.caption).foregroundStyle(.secondary)
                        Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }.buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, Palette.S.page)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(player.recent.prefix(10)) { t in
                        Button { player.playTrack(t, context: player.recent) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                CoverImage(url: t.coverURL, radius: 18).frame(width: 146, height: 146)
                                Text(t.name).font(TypeRole.cardTitle).lineLimit(1).foregroundStyle(.white)
                                Text(t.artists).font(TypeRole.caption).foregroundStyle(.secondary).lineLimit(1)
                            }.frame(width: 146)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, Palette.S.page)
            }
        }
    }

    private var recommendList: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("为你推荐").font(TypeRole.sectionTitle)
                Spacer()
                Button {
                    if let first = daily.first { player.playTrack(first, context: daily) }
                } label: {
                    HStack(spacing: 2) {
                        Text("播放全部").font(TypeRole.caption).foregroundStyle(.secondary)
                        Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }.buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, Palette.S.page)
            .padding(.bottom, 4)

            if loading {
                HStack { ProgressView().tint(Palette.accent); Text("正在加载推荐…").font(TypeRole.caption).foregroundStyle(.secondary) }
                    .padding(.horizontal, Palette.S.page)
            } else {
                ForEach(daily.prefix(12)) { t in
                    TuneFreeTrackRow(track: t, player: player, queue: daily)
                }
            }
        }
    }

    private func load() async {
        daily = await MusicSources.search("周杰伦", limit: 15, cookies: player.accounts.cookiesByProvider)
        loading = false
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
