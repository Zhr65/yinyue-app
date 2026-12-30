import Foundation
import SwiftUI
import UIKit

/// TuneFree「我的」页（原版 4.3.9 结构）：
/// 账户概览卡 / 听歌统计 / 快捷入口 / 账户分组 / 实验性功能 Beta / 关于与更新。
/// Coda 多平台多账号管理从「音乐平台账号」进入设置页。
@MainActor
struct ProfileView: View {
    @ObservedObject var player: PlayerService
    @ObservedObject var accounts: AccountStore
    var onSettings: () -> Void
    var onLogin: (String) -> Void

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                header
                accountCard
                statsRow
                quickSection
                accountGroupSection
                experimentalSection
                aboutSection
                Spacer(minLength: 170)
            }
            .padding(.top, 8)
        }
    }

    private var header: some View {
        HStack {
            Text("我的").font(.system(size: 32, weight: .bold))
            Spacer()
            Button(action: onSettings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }.buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, Palette.S.page)
    }

    private var accountCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(LinearGradient(colors: [Palette.accent, Palette.accentSoft],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "person.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 62, height: 62)
            VStack(alignment: .leading, spacing: 5) {
                Text(activeName)
                    .font(.system(size: 19, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                Text(activeSubtitle)
                    .font(.system(size: 13)).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
                Text("TuneFreeNext 会员 · 未开通")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.accent)
            }
            Spacer(minLength: 4)
            Button { onLogin("wy") } label: {
                Text(accounts.isLoggedIn("wy") ? "已登录" : "扫码登录")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 13).padding(.vertical, 8)
                    .background(Palette.accent, in: Capsule())
            }.buttonStyle(PlainButtonStyle())
        }
        .padding(16)
        .background(
            LinearGradient(colors: [Color(red: 0.42, green: 0.06, blue: 0.16),
                                    Color(red: 0.16, green: 0.05, blue: 0.09)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, Palette.S.page)
    }

    private var activeName: String {
        for code in accounts.order {
            if let a = accounts.account(code) { return a.nickname }
        }
        return "未登录"
    }

    private var activeSubtitle: String {
        for code in accounts.order {
            if let a = accounts.account(code) { return "\(PlatformPalette.name(code)) · \(a.nickname)" }
        }
        return "连接黑源账号，让音乐更懂你的喜好"
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            statItem(value: "\(player.liked.count)", label: "我喜欢的音乐")
            Rectangle().fill(Palette.hairline).frame(width: 1, height: 40)
            statItem(value: "\(player.recent.count)", label: "听过的歌曲")
            Rectangle().fill(Palette.hairline).frame(width: 1, height: 40)
            statItem(value: "0", label: "累计收听(分)")
        }
        .padding(.vertical, 14)
        .background(cardBackground)
        .padding(.horizontal, Palette.S.page)
    }

    private func statItem(value: String, label: String) -> some View {
        VStack(spacing: 5) {
            Text(value).font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
            Text(label).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var quickSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("快捷入口")
            HStack(spacing: 0) {
                quickButton(icon: "bell", title: "通知") { onSettings() }
                quickButton(icon: "person.badge.key", title: "黑源账号") { onLogin("wy") }
                quickButton(icon: "lock.shield", title: "账号安全") { onSettings() }
                quickButton(icon: "square.and.arrow.up", title: "我的分享") { onSettings() }
            }
            .padding(.vertical, 14)
            .background(cardBackground)
            .padding(.horizontal, Palette.S.page)
        }
    }

    private func quickButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Palette.accent)
                    .frame(width: 38, height: 38)
                    .background(Palette.accent.opacity(0.14), in: Circle())
                Text(title).font(.system(size: 11)).foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
        }.buttonStyle(PlainButtonStyle())
    }

    private var accountGroupSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("账户")
            VStack(spacing: 0) {
                groupRow(icon: "paintpalette", title: "外观与显示", value: "锦红流光") { onSettings() }
                groupRow(icon: "square.stack.3d.up", title: "音乐平台账号", value: "网易云 / QQ / 酷我") { onSettings() }
                groupRow(icon: "slider.horizontal.3", title: "播放设置", value: "客户端直连") { onSettings() }
                groupRow(icon: "arrow.triangle.2.circlepath", title: "云同步状态", value: "本机保存") { onSettings() }
                groupRow(icon: "folder", title: "本地音乐扫描", value: "") { onSettings() }
                groupRow(icon: "quote.bubble", title: "悬浮歌词", value: "") { onSettings() }
            }
            .padding(.horizontal, Palette.S.page)
        }
    }

    private var experimentalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                sectionTitle("实验性功能")
                Text("Beta")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.accent)
                    .padding(.horizontal, 9).padding(.vertical, 3)
                    .background(Palette.accent.opacity(0.18), in: Capsule())
                Spacer()
            }
            VStack(spacing: 0) {
                toggleRow(icon: "drop.fill", color: Color(red: 0.40, green: 0.45, blue: 0.95),
                          title: "动态流体背景", subtitle: "背景随歌曲封面色彩流动",
                          isOn: $player.experimental.fluidBackground)
                Divider().background(Palette.hairline).padding(.leading, 54)
                toggleRow(icon: "photo.fill", color: Color(red: 0.95, green: 0.36, blue: 0.50),
                          title: "动态歌曲封面", subtitle: "为支持的歌曲播放动态封面",
                          isOn: $player.experimental.dynamicArtwork)
                Divider().background(Palette.hairline).padding(.leading, 54)
                toggleRow(icon: "waveform", color: Color(red: 0.22, green: 0.74, blue: 0.46),
                          title: "音乐节奏响应", subtitle: "流体随低频节奏改变速度",
                          isOn: $player.experimental.rhythmReactive)
                Divider().background(Palette.hairline).padding(.leading, 54)
                toggleRow(icon: "square.3.layers.3d", color: Color(red: 0.26, green: 0.62, blue: 0.92),
                          title: "液态玻璃导航", subtitle: "导航与播放条呈现玻璃质感",
                          isOn: $player.experimental.liquidGlassChrome)
            }
            .background(cardBackground)
            .padding(.horizontal, Palette.S.page)
            Text("实验性视觉效果可能会增加设备耗电与发热。")
                .font(.system(size: 12)).foregroundStyle(.secondary)
                .padding(.horizontal, Palette.S.page + 4)
        }
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("关于与更新")
            VStack(spacing: 0) {
                groupRow(icon: "arrow.down.circle", title: "软件更新", value: "4.3.9") { onSettings() }
                groupRow(icon: "bubble.left.and.bubble.right", title: "反馈申诉", value: "") { onSettings() }
                groupRow(icon: "info.circle", title: "关于 TuneFreeNext", value: "0.1.0") { onSettings() }
            }
            .padding(.horizontal, Palette.S.page)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.white.opacity(0.055))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.075), lineWidth: 0.5)
            )
    }

    private func groupRow(icon: String, title: String, value: String,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.accent)
                    .frame(width: 24)
                Text(title).font(.system(size: 15, weight: .medium)).foregroundStyle(.white)
                Spacer(minLength: 4)
                if !value.isEmpty {
                    Text(value).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14).frame(height: 52)
            .contentShape(Rectangle())
        }.buttonStyle(PlainButtonStyle())
    }

    private func toggleRow(icon: String, color: Color, title: String, subtitle: String,
                           isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.18), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .medium)).foregroundStyle(.white)
                Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 6)
            Toggle("", isOn: isOn).labelsHidden().tint(.green)
        }
        .padding(.horizontal, 14).frame(height: 60)
    }
}
