import Foundation
import SwiftUI
import UIKit

/// TuneFree「资料库」页（原版 4.3.9 截图结构）：
/// 顶部居中「资料库」+ 右侧加号；六个入口行（本地音乐 / 收藏的歌单 / 创建的歌单 /
/// 喜欢的音乐 / 播放历史 / 下载的音乐）；下方「最近添加」2 列封面网格。
@MainActor
struct LibraryView: View {
    @ObservedObject var player: PlayerService
    var onSettings: () -> Void
    var onLogin: (String) -> Void
    @State private var showSearch = false

    init(player: PlayerService, onSettings: @escaping () -> Void,
         onLogin: @escaping (String) -> Void) {
        self.player = player
        self.onSettings = onSettings
        self.onLogin = onLogin
    }

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    entryList
                    recentAddedSection
                    Spacer(minLength: 170)
                }
                .padding(.top, 8)
            }
            .navigationDestination(isPresented: $showSearch) {
                SearchView(player: player)
            }
        }
    }

    private var header: some View {
        ZStack {
            Text("资料库").font(.system(size: 20, weight: .bold))
            HStack {
                Spacer()
                Button { showSearch = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .regular))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                }.buttonStyle(PlainButtonStyle())
                .accessibilityLabel("添加音乐")
            }
        }
        .padding(.horizontal, Palette.S.page)
    }

    private var entryList: some View {
        VStack(spacing: 0) {
            NavigationLink { collectionPage(.local) } label: {
                entryRow(icon: "folder", title: "本地音乐")
            }
            NavigationLink { collectionPage(.favoritePlaylists) } label: {
                entryRow(icon: "bookmark.fill", title: "收藏的歌单")
            }
            NavigationLink { collectionPage(.createdPlaylists) } label: {
                entryRow(icon: "music.note.list", title: "创建的歌单")
            }
            NavigationLink { collectionPage(.liked) } label: {
                entryRow(icon: "heart.fill", title: "喜欢的音乐")
            }
            NavigationLink { collectionPage(.history) } label: {
                entryRow(icon: "clock.fill", title: "播放历史")
            }
            NavigationLink { collectionPage(.downloads) } label: {
                entryRow(icon: "arrow.down.circle.fill", title: "下载的音乐")
            }
        }
        .padding(.horizontal, Palette.S.page)
    }

    private func entryRow(icon: String, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Palette.accent)
                .frame(width: 28, height: 28)
            Text(title).font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.32))
        }
        .padding(.vertical, 15)
        .contentShape(Rectangle())
    }

    private func collectionPage(_ route: LibraryRoute) -> some View {
        LibraryCollectionPage(route: route, player: player)
    }

    private var recentAddedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近添加")
                .font(.system(size: 24, weight: .bold))
                .padding(.horizontal, Palette.S.page)

            if player.recent.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "square.stack.3d.up")
                        .font(.system(size: 18)).foregroundStyle(.secondary)
                    Text("播放过的歌曲会出现在这里").font(.system(size: 14)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, Palette.S.page)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 18) {
                    ForEach(player.recent.prefix(10)) { t in
                        Button { player.playTrack(t, context: player.recent) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                CoverImage(url: t.coverURL, radius: 12)
                                    .aspectRatio(1, contentMode: .fit)
                                Text(t.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .lineLimit(1).foregroundStyle(.white)
                                Text(t.artists)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.secondary).lineLimit(1)
                            }
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, Palette.S.page)
            }
        }
    }
}

enum LibraryRoute: String, Hashable {
    case local, favoritePlaylists, createdPlaylists, liked, history, downloads

    var title: String {
        switch self {
        case .local: return "本地音乐"
        case .favoritePlaylists: return "收藏的歌单"
        case .createdPlaylists: return "创建的歌单"
        case .liked: return "喜欢的音乐"
        case .history: return "播放历史"
        case .downloads: return "下载的音乐"
        }
    }

    var emptyText: String {
        switch self {
        case .local: return "还没有扫描到本地音乐"
        case .favoritePlaylists: return "还没有收藏的歌单"
        case .createdPlaylists: return "还没有创建的歌单"
        case .liked: return "在歌曲菜单或播放页点亮红心，歌曲就会出现在这里"
        case .history: return "播放过的歌曲会出现在这里"
        case .downloads: return "还没有下载的歌曲"
        }
    }
}

@MainActor
struct LibraryCollectionPage: View {
    let route: LibraryRoute
    @ObservedObject var player: PlayerService

    private var tracks: [Track] {
        switch route {
        case .history:
            return player.recent
        case .liked:
            var seen = Set<String>()
            var out: [Track] = []
            for t in player.recent + player.queue where player.liked.contains(t.key) && !seen.contains(t.key) {
                seen.insert(t.key)
                out.append(t)
            }
            return out
        case .local, .favoritePlaylists, .createdPlaylists, .downloads:
            return []
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if tracks.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: route == .liked ? "heart" : "music.note")
                            .font(.system(size: 34)).foregroundStyle(Palette.accent.opacity(0.8))
                        Text(route.emptyText)
                            .font(.system(size: 14)).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 90)
                    .padding(.horizontal, 36)
                } else {
                    HStack {
                        Text("\(tracks.count) 首歌曲").font(.system(size: 13)).foregroundStyle(.secondary)
                        Spacer()
                        Button { player.playAll(tracks) } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "play.fill").font(.system(size: 11))
                                Text("播放全部").font(.system(size: 13, weight: .semibold))
                            }.foregroundStyle(Palette.accent)
                        }.buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, Palette.S.page).padding(.top, 6)
                    ForEach(tracks) { t in
                        TuneFreeTrackRow(track: t, player: player, queue: tracks)
                    }
                }
                Spacer(minLength: 120)
            }
            .padding(.top, 8)
        }
        .background(Palette.ink.ignoresSafeArea())
        .navigationTitle(route.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 搜索结果页（内置多源聚合）。
@MainActor
struct SearchView: View {
    @ObservedObject var player: PlayerService
    var initialQuery: String = ""
    @State private var query: String
    @State private var results: [Track] = []
    @State private var loading = false

    init(player: PlayerService, initialQuery: String = "") {
        self.player = player
        _query = State(initialValue: initialQuery)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Palette.accent)
                TextField("搜索歌曲、歌手", text: $query)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(.vertical, 10)
                    .submitLabel(.search)
                    .onSubmit { Task { await runSearch() } }
            }
            .padding(.horizontal, 14)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.accent.opacity(0.6), lineWidth: 1))
            .padding(.horizontal, Palette.S.page)

            if loading {
                Spacer()
                ProgressView().tint(Palette.accent)
                Spacer()
            } else if results.isEmpty {
                Spacer()
                Text(query.isEmpty ? "输入关键词开始搜索" : "没有找到「\(query)」")
                    .font(TypeRole.body).foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(results) { t in
                            TuneFreeTrackRow(track: t, player: player, queue: results)
                        }
                    }
                }
            }
        }
        .padding(.top, 12)
        .background(Palette.ink.ignoresSafeArea())
        .navigationTitle("搜索")
        .navigationBarTitleDisplayMode(.inline)
        .task { if !initialQuery.isEmpty { await runSearch() } }
    }

    private func runSearch() async {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        loading = true
        results = await MusicSources.search(query, limit: 40, cookies: player.accounts.cookiesByProvider)
        loading = false
    }
}
