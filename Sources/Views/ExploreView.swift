import Foundation
import SwiftUI
import UIKit

/// TuneFree「搜索」页：品红描边搜索框 + 热门搜索胶囊 + 结果列表。
@MainActor
struct ExploreView: View {
    @ObservedObject var player: PlayerService
    var onOpenSearch: () -> Void
    @State private var query = ""
    @State private var results: [Track] = []
    @State private var loading = false
    @State private var searched = false

    init(player: PlayerService, onOpenSearch: @escaping () -> Void) {
        self.player = player
        self.onOpenSearch = onOpenSearch
    }

    private let hot = ["周杰伦", "林俊杰", "陈奕迅", "邓紫棋", "薛之谦",
                       "晴天", "七里香", "稻香", "孤勇者", "后来"]

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("搜索").font(TypeRole.display)
                    Text("网易云 · QQ 音乐 · 酷我").font(TypeRole.meta).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, Palette.S.page)
            .padding(.top, 10)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15)).foregroundStyle(Palette.accent)
                TextField("搜索歌曲、歌手、专辑", text: $query)
                    .textFieldStyle(PlainTextFieldStyle())
                    .font(TypeRole.body)
                    .foregroundStyle(.white)
                    .submitLabel(.search)
                    .onSubmit { Task { await runSearch() } }
                if !query.isEmpty {
                    Button {
                        query = ""
                        results = []
                        searched = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }.buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 12)
            .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.accent, lineWidth: 1.2))
            .padding(.horizontal, Palette.S.page)
            .padding(.top, 14)

            if searched {
                resultsContent
            } else {
                hotContent
            }
        }
    }

    private var hotContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 6) {
                    Text("热门搜索").font(TypeRole.sectionTitle)
                    Text("🔥").font(.system(size: 17))
                }
                .padding(.horizontal, Palette.S.page)

                // 流式胶囊布局：用 LazyVGrid 固定三列模拟 TuneFree 热词排布
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ], alignment: .leading, spacing: 10) {
                    ForEach(Array(hot.enumerated()), id: \.offset) { i, kw in
                        Button {
                            query = kw
                            Task { await runSearch() }
                        } label: {
                            HStack(spacing: 4) {
                                if i < 3 { Text("🔥").font(.system(size: 11)) }
                                Text(kw).font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white).lineLimit(1)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Color.white.opacity(0.08), in: Capsule())
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, Palette.S.page)

                HStack(spacing: 6) {
                    Image(systemName: "square.grid.2x2.fill").font(.system(size: 12)).foregroundStyle(.secondary)
                    Text("聚合三大平台结果，逐一播放；登录后可解锁更高音质")
                        .font(TypeRole.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, Palette.S.page)
                .padding(.top, 6)

                Spacer(minLength: 180)
            }
            .padding(.top, 22)
        }
    }

    private var resultsContent: some View {
        VStack(spacing: 0) {
            HStack {
                Text("搜索结果").font(TypeRole.sectionTitle)
                Spacer()
                if !results.isEmpty {
                    Button {
                        player.playAll(results)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "play.fill").font(.system(size: 12)).foregroundStyle(Palette.accent)
                            Text("播放全部").font(TypeRole.caption).foregroundStyle(Palette.accent)
                        }
                    }.buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, Palette.S.page)
            .padding(.vertical, 10)

            if loading {
                Spacer()
                ProgressView().tint(Palette.accent)
                Spacer()
            } else if results.isEmpty {
                Spacer()
                Text("没有找到「\(query)」").font(TypeRole.body).foregroundStyle(.secondary)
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
    }

    private func runSearch() async {
        let kw = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !kw.isEmpty else { return }
        searched = true
        loading = true
        results = await MusicSources.search(kw, limit: 40, cookies: player.accounts.cookiesByProvider)
        loading = false
    }
}
