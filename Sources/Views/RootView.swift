import Foundation
import SwiftUI
import UIKit

/// 根视图：TuneFree 流体背景 + 4 tab（发现 / 资料库 / 我的 / 搜索）+ TuneFree 玻璃迷你播放器。
/// tab 栏样式与登录 Sheet 沿用 Coda；其余可见外观对齐 TuneFreeNext 4.3.9。
@MainActor
struct RootView: View {
    @State private var tab = 0
    @State private var showSettings = false
    @State private var showLogin: LoginTarget? = nil
    @State private var showPlayer = false
    @StateObject private var accounts = AccountStore()
    @StateObject private var player: PlayerService

    init() {
        let acc = AccountStore()
        _accounts = StateObject(wrappedValue: acc)
        _player = StateObject(wrappedValue: PlayerService(accounts: acc))
    }

    var body: some View {
        // 用 GeometryReader 把根容器锁死在屏幕宽度：
        // maxWidth:.infinity 不会限制子视图 ideal 宽度，520pt 流体圆会把整页撑宽并左移，
        // 导致标题/卡片被裁、底栏点击命中错位。固定 width/height 后布局与命中完全对齐屏幕。
        GeometryReader { g in
            ZStack {
                Palette.ink.ignoresSafeArea()
                FluidBackdrop(player: player)
                    .frame(width: g.size.width, height: g.size.height)
                    .clipped()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                VStack(spacing: 0) {
                    // 不用 PageTabViewStyle：其横向分页 UIScrollView 在 iOS 16 会把命中区
                    // 向下扩张，吞掉紧挨其下的胶囊底栏点击（表现为只能左右滑、点 tap 无反应）。
                    currentPage
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()

                    if player.current != nil { MiniPlayer(player: player, onOpen: { showPlayer = true }) }
                    CapsuleTabBar(tab: $tab, glass: player.experimental.liquidGlassChrome)
                        .zIndex(1)
                }
                .frame(width: g.size.width, height: g.size.height)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(accounts: accounts, player: player, onLogin: { showLogin = LoginTarget(id: $0) })
        }
        .sheet(item: $showLogin) { target in
            LoginSheet(initial: target.id).environmentObject(accounts)
        }
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerView(player: player, accounts: accounts)
        }
    }
}

/// TuneFree 流体背景：默认静态红晕；实验性「动态流体背景」开启后封面主色缓慢流动，
/// 「音乐节奏响应」开启后随音频电平脉动。
@MainActor
struct FluidBackdrop: View {
    @ObservedObject var player: PlayerService
    var body: some View {
        ZStack {
            RadialGradient(
                colors: [Palette.accent.opacity(0.20), Palette.accent.opacity(0)],
                center: UnitPoint(x: 0.78, y: 0.05), startRadius: 0, endRadius: 320
            )
            .ignoresSafeArea()

            if player.experimental.fluidBackground {
                FluidLayer(player: player)
            } else if player.experimental.rhythmReactive && player.playing {
                // 只开「音乐节奏响应」时也能看到随音频电平脉动的光晕。
                let c = player.current != nil ? player.dominantColor : Palette.accent
                Circle()
                    .fill(RadialGradient(colors: [c.opacity(0.42), c.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 230))
                    .frame(width: 460, height: 460)
                    .scaleEffect(1 + player.beatLevel * 0.22)
                    .opacity(0.55 + player.beatLevel * 0.45)
                    .blur(radius: 22)
                    .animation(.easeOut(duration: 0.18), value: player.beatLevel)
                    .ignoresSafeArea()
            }
        }
    }
}

@MainActor
struct FluidLayer: View {
    @ObservedObject var player: PlayerService
    @State private var drift = false

    var body: some View {
        let cover = player.current != nil ? player.dominantColor : Palette.accent
        let pulse = player.experimental.rhythmReactive && player.playing
            ? 1 + player.beatLevel * 0.16 : 1.0
        return ZStack {
            Circle()
                .fill(RadialGradient(
                    colors: [cover.opacity(0.42), cover.opacity(0.16), cover.opacity(0)],
                    center: .center, startRadius: 0, endRadius: 260))
                .frame(width: 520, height: 520)
                .offset(x: drift ? 70 : -90, y: drift ? -50 : 60)
                .scaleEffect(pulse)
            Circle()
                .fill(RadialGradient(
                    colors: [Palette.accent.opacity(0.26), Palette.accent.opacity(0)],
                    center: .center, startRadius: 0, endRadius: 240))
                .frame(width: 460, height: 460)
                .offset(x: drift ? -110 : 90, y: drift ? 90 : -70)
                .scaleEffect(2 - pulse)
        }
        .blur(radius: 28)
        .animation(.easeOut(duration: 0.18), value: player.beatLevel)
        .animation(.easeInOut(duration: 8).repeatForever(autoreverses: true), value: drift)
        .onAppear { drift = true }
        .ignoresSafeArea()
    }
}

private extension RootView {
    @ViewBuilder
    var currentPage: some View {
        if tab == 0 { RecommendView(player: player, onOpenSearch: { tab = 3 }) }
        if tab == 1 { LibraryView(player: player, onSettings: { showSettings = true },
                                  onLogin: { showLogin = LoginTarget(id: $0) }) }
        if tab == 2 { ProfileView(player: player, accounts: accounts,
                                  onSettings: { showSettings = true },
                                  onLogin: { showLogin = LoginTarget(id: $0) }) }
        if tab == 3 { ExploreView(player: player, onOpenSearch: {}) }
    }
}

struct LoginTarget: Identifiable { let id: String }

/// Coda 玻璃胶囊底栏：选中项 #EC4949 高亮，无圆形底。
@MainActor
struct CapsuleTabBar: View {
    @Binding var tab: Int
    var glass: Bool = false
    private let items: [(String, String)] = [
        ("compass", "探索"), ("square.stack.3d.up", "资料库"),
        ("person", "我的"), ("magnifyingglass", "搜索")
    ]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<items.count, id: \.self) { i in
                Button { tab = i } label: {
                    VStack(spacing: 3) {
                        Image(systemName: items[i].0)
                            .font(.system(size: 21, weight: tab == i ? .semibold : .regular))
                        Text(items[i].1).font(.system(size: 10, weight: .medium))
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(tab == i ? Palette.codaAccent : .secondary)
                    .background(tab == i ? Palette.codaAccent.opacity(0.12) : .clear,
                                in: Capsule())
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityIdentifier("tab_\(i)")
                .accessibilityLabel(items[i].1)
            }
        }
        .padding(5)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule().fill(LinearGradient(
                colors: glass ? [Color.white.opacity(0.22), Color.white.opacity(0.02), Color.clear]
                              : [Color.clear, Color.clear],
                startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(Capsule().stroke(Color.white.opacity(glass ? 0.34 : 0.12), lineWidth: glass ? 1.1 : 0.7))
        .shadow(color: glass ? Color.white.opacity(0.10) : .clear, radius: 14, y: -2)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}

/// TuneFree 玻璃胶囊迷你播放器：圆角封面 + 圆形播放/下一首 + 底部细进度线。
@MainActor
struct MiniPlayer: View {
    @ObservedObject var player: PlayerService
    var onOpen: () -> Void
    var body: some View {
        Button(action: onOpen) {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    CoverImage(url: player.current?.coverURL ?? "", radius: 9)
                        .frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.current?.name ?? "").font(TypeRole.cardTitle).lineLimit(1)
                        Text(player.errorMessage ?? (player.current?.artists ?? ""))
                            .font(TypeRole.caption)
                            .foregroundStyle(player.errorMessage == nil ? Color.secondary : Palette.accent)
                            .lineLimit(1)
                    }
                    Spacer()
                    if player.loading {
                        ProgressView().tint(Palette.accent)
                    } else {
                        Image(systemName: player.playing ? "pause.fill" : "play.fill")
                            .font(.system(size: 18)).foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Palette.accent.opacity(0.22), in: Circle())
                            .onTapGesture { player.togglePlay() }
                    }
                    Image(systemName: "forward.end.fill").font(.system(size: 18))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Palette.accent.opacity(0.22), in: Circle())
                        .onTapGesture { player.next() }
                }
                .padding(.horizontal, 8).padding(.vertical, 7)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white.opacity(0.10)).frame(height: 1.5)
                        Rectangle()
                            .fill(Palette.accent)
                            .frame(width: g.size.width * (player.duration > 0 ? player.position / player.duration : 0),
                                   height: 1.5)
                    }
                }
                .frame(height: 1.5)
                .padding(.horizontal, 52)
            }
            .background(.regularMaterial, in: Capsule())
            .clipShape(Capsule())
            .overlay(
                Capsule().fill(LinearGradient(
                    colors: player.experimental.liquidGlassChrome
                        ? [Color.white.opacity(0.20), Color.clear, Color.white.opacity(0.05)]
                        : [Color.clear, Color.clear],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                Capsule().stroke(
                    player.experimental.liquidGlassChrome
                        ? Color.white.opacity(0.34) : Color.white.opacity(0.12),
                    lineWidth: player.experimental.liquidGlassChrome ? 1.1 : 0.7)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }
}

/// TuneFree 封面：暗红棕斜向渐变占位 + 白色音符。
@MainActor
struct CoverImage: View {
    let url: String
    var radius: CGFloat = Palette.R.cover
    var dynamicEffect: Bool = false
    @State private var image: UIImage?

    @State private var breathe = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(LinearGradient(colors: Palette.coverPlaceholder,
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            if let img = image {
                Image(uiImage: img).resizable().scaledToFill()
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            } else {
                Image(systemName: "music.note").font(.system(size: 28)).foregroundStyle(.white.opacity(0.55))
            }
            if dynamicEffect {
                GeometryReader { g in
                    LinearGradient(colors: [.clear, .white.opacity(0.22), .clear],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width * 0.55)
                        .offset(x: breathe ? g.size.width * 1.05 : -g.size.width * 0.65)
                        .blur(radius: 10)
                }
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .allowsHitTesting(false)
            }
        }
        .scaleEffect(dynamicEffect && breathe ? 1.025 : 1.0)
        .animation(dynamicEffect
                   ? .easeInOut(duration: 3.2).repeatForever(autoreverses: true)
                   : .easeOut(duration: 0.2), value: breathe)
        .onAppear { breathe = dynamicEffect }
        .onChange(of: dynamicEffect) { on in breathe = on }
        .task(id: url) {
            guard let u = URL(string: url), !url.isEmpty else { image = nil; return }
            do {
                let (data, _) = try await URLSession.shared.data(from: u)
                image = UIImage(data: data)
            } catch { image = nil }
        }
    }
}
