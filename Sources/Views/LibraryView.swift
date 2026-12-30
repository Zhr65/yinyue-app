import Foundation
import SwiftUI
import UIKit

/// TuneFree「资料库」页：双统计卡 + 最近播放 2 列封面网格。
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
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("资料库").font(TypeRole.display)
                            Text("本地收藏与最近播放").font(TypeRole.meta).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { showSearch = true } label: {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 17)).foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.white.opacity(0.09), in: Circle())
                        }.buttonStyle(PlainButtonStyle())
                        Button(action: onSettings) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 20)).foregroundStyle(Palette.accent)
                                .frame(width: 36, height: 36)
                                .background(Color.white.opacity(0.09), in: Circle())
                        }.buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, Palette.S.page)

                    statCards
                    recentGrid
                    Spacer(minLength: 160)
                }
                .padding(.top, 10)
            }
            .navigationDestination(isPresented: $showSearch) {
                SearchView(player: player)
            }
        }
    }

    private var statCards: some View {
        HStack(spacing: 12) {
            Button {
                if let first = player.recent.first {
                    player.playTrack(first, context: player.recent.filter { player.liked.contains($0.key) })
                }
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Image(systemName: "heart.fill").font(.system(size: 20))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(.white.opacity(0.22), in: Circle())
                    Spacer()
                    Text("我喜欢的音乐").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    Text("\(player.liked.count) 首").font(TypeRole.caption).foregroundStyle(.white.opacity(0.80))
                }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 156, alignment: .leading)
                .background(
                    LinearGradient(colors: [Color(red: 1.0, green: 0.36, blue: 0.42),
                                            Color(red: 1.0, green: 0.216, blue: 0.373)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }.buttonStyle(PlainButtonStyle())

            Button {
                if let first = player.recent.first { player.playTrack(first, context: player.recent) }
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Image(systemName: "clock").font(.system(size: 20))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 38, height: 38)
                        .background(Palette.accent.opacity(0.16), in: Circle())
                    Spacer()
                    Text("最近播放").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                    Text("\(player.recent.count) 首").font(TypeRole.caption).foregroundStyle(.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 156, alignment: .leading)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.hairline, lineWidth: 0.7))
            }.buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, Palette.S.page)
    }

    private var recentGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("最近播放").font(TypeRole.sectionTitle)
                Spacer()
                Button {
                    if let first = player.recent.first { player.playTrack(first, context: player.recent) }
                } label: {
                    HStack(spacing: 2) {
                        Text("播放全部").font(TypeRole.caption).foregroundStyle(.secondary)
                        Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }.buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, Palette.S.page)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                      spacing: 18) {
                ForEach(player.recent.prefix(10)) { t in
                    Button { player.playTrack(t, context: player.recent) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            CoverImage(url: t.coverURL, radius: 18)
                                .aspectRatio(1, contentMode: .fit)
                            Text(t.name).font(TypeRole.cardTitle).lineLimit(1).foregroundStyle(.white)
                            Text(t.artists).font(TypeRole.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }.buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, Palette.S.page)
        }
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
                List {
                    ForEach(Array(results.enumerated()), id: \.element.key) { _, t in
                        TuneFreeTrackRow(track: t, player: player, queue: results)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }.listStyle(PlainListStyle())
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
