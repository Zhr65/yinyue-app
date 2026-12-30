import Foundation
import SwiftUI
import UIKit

/// TuneFree「搜索」页（原版 4.3.9 截图结构）：
/// 顶部返回箭头 + 「搜索音乐」输入框 + 右侧「红源」来源胶囊；
/// 默认「分类浏览」2 列大图卡（综艺 / 流行 / 怀旧 / 清晨 / 华语 / 影视原声 / 摇滚 / 夜晚 / 清新 / 跑步…），
/// 输入关键词后切到聚合搜索结果。
@MainActor
struct ExploreView: View {
    @ObservedObject var player: PlayerService
    var onOpenSearch: () -> Void
    @State private var query = ""
    @State private var results: [Track] = []
    @State private var loading = false
    @State private var searched = false
    @State private var sourceIndex = 0

    private let sourceNames = ["全部", "网易云", "QQ 音乐", "酷我", "汽水"]
    private let sourceCodes = ["", "wy", "qq", "kw", "qs"]

    private let categories: [BrowseCategory] = [
        .init(name: "综艺", keyword: "综艺", symbol: "mic.fill",
              colors: [Color(red: 0.55, green: 0.02, blue: 0.08), Color(red: 0.20, green: 0.02, blue: 0.05)]),
        .init(name: "流行", keyword: "流行", symbol: "sparkles",
              colors: [Color(red: 0.86, green: 0.22, blue: 0.40), Color(red: 0.45, green: 0.07, blue: 0.26)]),
        .init(name: "怀旧", keyword: "怀旧", symbol: "cassette.fill",
              colors: [Color(red: 0.72, green: 0.40, blue: 0.08), Color(red: 0.28, green: 0.13, blue: 0.04)]),
        .init(name: "清晨", keyword: "清晨", symbol: "sunrise.fill",
              colors: [Color(red: 0.95, green: 0.42, blue: 0.22), Color(red: 0.46, green: 0.18, blue: 0.14)]),
        .init(name: "华语", keyword: "华语", symbol: "fan.fill",
              colors: [Color(red: 0.62, green: 0.05, blue: 0.12), Color(red: 0.24, green: 0.02, blue: 0.07)]),
        .init(name: "影视原声", keyword: "影视原声", symbol: "film.fill",
              colors: [Color(red: 0.20, green: 0.16, blue: 0.48), Color(red: 0.07, green: 0.06, blue: 0.22)]),
        .init(name: "摇滚", keyword: "摇滚", symbol: "guitars.fill",
              colors: [Color(red: 0.58, green: 0.06, blue: 0.08), Color(red: 0.22, green: 0.02, blue: 0.03)]),
        .init(name: "夜晚", keyword: "夜晚", symbol: "moon.stars.fill",
              colors: [Color(red: 0.05, green: 0.10, blue: 0.30), Color(red: 0.02, green: 0.04, blue: 0.12)]),
        .init(name: "清新", keyword: "清新", symbol: "leaf.fill",
              colors: [Color(red: 0.05, green: 0.36, blue: 0.22), Color(red: 0.02, green: 0.14, blue: 0.10)]),
        .init(name: "跑步", keyword: "跑步", symbol: "figure.run",
              colors: [Color(red: 0.08, green: 0.34, blue: 0.52), Color(red: 0.03, green: 0.12, blue: 0.22)]),
        .init(name: "治愈", keyword: "治愈", symbol: "heart.fill",
              colors: [Color(red: 0.82, green: 0.32, blue: 0.50), Color(red: 0.38, green: 0.10, blue: 0.24)]),
        .init(name: "经典", keyword: "经典", symbol: "star.fill",
              colors: [Color(red: 0.52, green: 0.38, blue: 0.12), Color(red: 0.22, green: 0.14, blue: 0.04)]),
        .init(name: "电子", keyword: "电子", symbol: "waveform.path.ecg",
              colors: [Color(red: 0.18, green: 0.32, blue: 0.72), Color(red: 0.05, green: 0.10, blue: 0.30)]),
        .init(name: "民谣", keyword: "民谣", symbol: "music.note",
              colors: [Color(red: 0.38, green: 0.30, blue: 0.16), Color(red: 0.16, green: 0.12, blue: 0.06)])
    ]

    init(player: PlayerService, onOpenSearch: @escaping () -> Void) {
        self.player = player
        self.onOpenSearch = onOpenSearch
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            if searched {
                resultsContent
            } else {
                browseContent
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    query = ""
                    results = []
                    searched = false
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 44)
                }.buttonStyle(PlainButtonStyle())

                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                TextField("搜索音乐", text: $query)
                    .textFieldStyle(PlainTextFieldStyle())
                    .font(.system(size: 15))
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
                            .font(.system(size: 15)).foregroundStyle(.secondary)
                    }.buttonStyle(PlainButtonStyle())
                }
                Image(systemName: "waveform")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.accent)
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(Color.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {
                sourceIndex = (sourceIndex + 1) % sourceNames.count
                if searched { Task { await runSearch() } }
            } label: {
                HStack(spacing: 5) {
                    Circle().fill(Palette.accent).frame(width: 7, height: 7)
                    Text(sourceIndex == 0 ? "红源" : sourceNames[sourceIndex])
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                    Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .frame(width: 86, height: 44)
                .background(Color.white.opacity(0.075), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }.buttonStyle(PlainButtonStyle())
            .accessibilityLabel("选择音源，当前\(sourceNames[sourceIndex])")
        }
        .padding(.horizontal, Palette.S.page)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    // MARK: - 分类浏览

    private var browseContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("分类浏览")
                    .font(.system(size: 26, weight: .bold))
                    .padding(.horizontal, Palette.S.page)
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    ForEach(categories) { cat in
                        Button {
                            query = cat.keyword
                            Task { await runSearch() }
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                LinearGradient(colors: cat.colors,
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                                Image(systemName: cat.symbol)
                                    .font(.system(size: 60, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.17))
                                    .offset(x: 84, y: -14)
                                Text(cat.name)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(14)
                            }
                            .frame(height: 144)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, Palette.S.page)
                Spacer(minLength: 170)
            }
            .padding(.top, 18)
        }
    }

    // MARK: - 搜索结果

    private var resultsContent: some View {
        VStack(spacing: 0) {
            HStack {
                Text("搜索结果").font(.system(size: 24, weight: .bold))
                Spacer()
                if !results.isEmpty {
                    Button { player.playAll(results) } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "play.fill").font(.system(size: 11))
                            Text("播放全部").font(.system(size: 13, weight: .semibold))
                        }.foregroundStyle(Palette.accent)
                    }.buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, Palette.S.page)
            .padding(.top, 14).padding(.bottom, 8)

            if loading {
                Spacer()
                ProgressView().tint(Palette.accent)
                Spacer()
            } else if results.isEmpty {
                Spacer()
                Text("没有找到「\(query)」").font(.system(size: 14)).foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(results) { t in
                            TuneFreeTrackRow(track: t, player: player, queue: results)
                        }
                    }
                    .padding(.bottom, 160)
                }
            }
        }
    }

    private func runSearch() async {
        let kw = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !kw.isEmpty else { return }
        searched = true
        loading = true
        var all = await MusicSources.search(kw, limit: 40, cookies: player.accounts.cookiesByProvider)
        let code = sourceCodes[sourceIndex]
        if !code.isEmpty {
            all = all.filter { $0.source == code }
        }
        results = all
        loading = false
    }
}

private struct BrowseCategory: Identifiable {
    let id = UUID()
    let name: String
    let keyword: String
    let symbol: String
    let colors: [Color]
}
