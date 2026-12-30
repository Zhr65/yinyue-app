import Foundation
import SwiftUI
import UIKit

/// 设置页：TuneFree 4.3.9 的分组卡片外观 + Coda 多平台多账号登录机制
/// （切换 / 启用关闭 / 有效性 / 导入导出）。实验性功能四项直接绑定 PlayerService。
@MainActor
struct SettingsView: View {
    @ObservedObject var accounts: AccountStore
    @ObservedObject var player: PlayerService
    var onLogin: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false
    @State private var message = ""

    init(accounts: AccountStore, player: PlayerService,
         onLogin: @escaping (String) -> Void) {
        self.accounts = accounts
        self.player = player
        self.onLogin = onLogin
    }

    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 19) {
                    header
                    sectionTitle("常规")
                    generalCard
                    sectionTitle("账号管理")
                    accountsCard
                    sectionTitle("实验性功能", beta: true)
                    experimentalCard
                    footerHint
                    VStack(alignment: .leading, spacing: 19) {
                        sectionTitle("偏好")
                        preferenceCard
                        Spacer(minLength: 40)
                    }
                }
                .padding(.horizontal, Palette.S.page)
                .padding(.top, 8)
            }
            .background(Palette.ink.ignoresSafeArea())
            .task { await accounts.refreshMemberships() }
        }
    }

    private var header: some View {
        ZStack {
            Text("设置").font(.system(size: 20, weight: .bold))
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                }.buttonStyle(PlainButtonStyle())
                Spacer()
                Button("完成") { dismiss() }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Palette.accent)
            }
        }
    }

    private func sectionTitle(_ title: String, beta: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            if beta {
                Text("Beta")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.accent)
                    .padding(.horizontal, 9).padding(.vertical, 3)
                    .background(Palette.accent.opacity(0.18), in: Capsule())
            }
            Spacer()
        }
        .padding(.top, 2)
    }

    private var generalCard: some View {
        VStack(spacing: 0) {
            HStack {
                Text("深浅模式").font(.system(size: 15, weight: .medium))
                Spacer()
                Text("深色").font(.system(size: 14)).foregroundStyle(.secondary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16).frame(height: 54)
            Divider().background(Palette.hairline).padding(.leading, 16)
            HStack {
                Text("资料库分类顺序").font(.system(size: 15, weight: .medium))
                Spacer()
                Text("本地音乐优先").font(.system(size: 14)).foregroundStyle(.secondary)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16).frame(height: 54)
        }
        .background(cardBackground)
    }

    private var accountsCard: some View {
        VStack(spacing: 8) {
            ForEach(Array(accounts.order.enumerated()), id: \.offset) { _, code in
                accountGroup(code)
            }
            Divider().background(Palette.hairline).padding(.vertical, 2)
            actionRow(icon: "person.badge.plus", title: "登录账号") {
                onLogin(firstUnsigned())
            }
            actionRow(icon: copied ? "checkmark.circle" : "square.and.arrow.up",
                      title: copied ? "已复制到剪贴板" : "导出登录数据到剪贴板") {
                do {
                    UIPasteboard.general.string = try accounts.exportLoginData()
                    copied = true
                    message = "登录数据已复制到剪贴板"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copied = false }
                } catch { message = error.localizedDescription }
            }
            actionRow(icon: "square.and.arrow.down", title: "从剪贴板导入登录数据") {
                do {
                    let n = try accounts.importLoginData(UIPasteboard.general.string ?? "")
                    message = n > 0 ? "已导入 \(n) 个账号，可在列表中启用" : "当前账号已登录，无需重复导入"
                } catch { message = error.localizedDescription }
            }
            if !message.isEmpty {
                Text(message)
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4).padding(.top, 2)
            }
            Text("轻点卡片启用或切换平台账号；登录数据遵循 Coda 格式，Cookie 只保存在本机，播放直接走你的网络。")
                .font(.system(size: 12)).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4).padding(.top, 2)
        }
    }

    private var experimentalCard: some View {
        VStack(spacing: 0) {
            experimentalRow(icon: "drop.fill", color: Color(red: 0.40, green: 0.45, blue: 0.95),
                            title: "动态流体背景", subtitle: "背景随歌曲封面色彩流动",
                            isOn: $player.experimental.fluidBackground)
            experimentalRow(icon: "photo.fill", color: Color(red: 0.95, green: 0.36, blue: 0.50),
                            title: "动态歌曲封面", subtitle: "为支持的歌曲播放动态封面",
                            isOn: $player.experimental.dynamicArtwork)
            experimentalRow(icon: "waveform", color: Color(red: 0.22, green: 0.74, blue: 0.46),
                            title: "音乐节奏响应", subtitle: "流体随低频节奏改变速度",
                            isOn: $player.experimental.rhythmReactive)
            experimentalRow(icon: "square.3.layers.3d", color: Color(red: 0.26, green: 0.62, blue: 0.92),
                            title: "液态玻璃导航", subtitle: "导航与播放条呈现玻璃质感",
                            isOn: $player.experimental.liquidGlassChrome)
        }
        .background(cardBackground)
    }

    private var footerHint: some View {
        Text("实验性视觉效果可能会增加设备耗电与发热。")
            .font(.system(size: 12)).foregroundStyle(.secondary)
            .padding(.horizontal, 4).padding(.top, -4)
    }

    private var preferenceCard: some View {
        VStack(spacing: 0) {
            prefRow(title: "外观", value: "锦红流光")
            Divider().background(Palette.hairline).padding(.leading, 16)
            prefRow(title: "音源", value: "网易云 / QQ / 酷我")
            Divider().background(Palette.hairline).padding(.leading, 16)
            prefRow(title: "关于", value: "0.1.0")
        }
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.white.opacity(0.055))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.075), lineWidth: 0.5)
            )
    }

    private func prefRow(title: String, value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 15, weight: .medium))
            Spacer()
            Text(value).font(.system(size: 14)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16).frame(height: 52)
    }

    private func actionRow(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.accent).frame(width: 24)
                Text(title).font(.system(size: 15, weight: .medium)).foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14).frame(height: 46)
            .contentShape(Rectangle())
        }.buttonStyle(PlainButtonStyle())
    }

    private func experimentalRow(icon: String, color: Color, title: String, subtitle: String,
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
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(.green)
        }
        .padding(.horizontal, 14).frame(height: 60)
    }

    private func firstUnsigned() -> String {
        for p in accounts.order where p != "bd" && !accounts.isLoggedIn(p) { return p }
        return "wy"
    }

    /// 一个平台下可能有多个账号，展示为堆叠的 Coda 渐变账号卡。
    private func accountGroup(_ code: String) -> some View {
        let items = accounts.accounts(of: code)
        return VStack(spacing: 8) {
            if items.isEmpty {
                accountCard(code: code, item: nil)
            } else {
                ForEach(items) { item in
                    accountCard(code: code, item: item)
                }
            }
        }
    }

    /// Coda 平台渐变账号卡 + 圆形头像 + 勾选/减号标记 + 有效性/会员。
    private func accountCard(code: String, item: MusicAccount?) -> some View {
        let on = item != nil && item!.enabled && AccountStore.hasCredential(item!)
        let status = item.map { accounts.validity[$0.id] ?? "" } ?? ""
        return HStack(spacing: 12) {
            ZStack {
                if let item, !item.avatarURL.isEmpty, let url = URL(string: item.avatarURL),
                   let data = try? Data(contentsOf: url), let img = UIImage(data: data) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .clipShape(Circle())
                } else {
                    Circle().stroke(style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .foregroundStyle(.white.opacity(0.5))
                    Image(systemName: "person.fill").foregroundStyle(.white.opacity(0.55))
                }
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Image(systemName: code == "wy" ? "music.note.circle" : "music.note")
                        .font(.system(size: 14))
                    Text(PlatformPalette.name(code)).font(TypeRole.cardTitle)
                }
                if let item {
                    HStack(spacing: 5) {
                        Circle().fill(status == "失效" ? .red : .green).frame(width: 7, height: 7)
                        Text("\(item.nickname)\(item.membership.isEmpty ? "" : " · \(item.membership)")")
                            .font(TypeRole.caption).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                    }
                } else {
                    Text("未登录").font(TypeRole.caption).foregroundStyle(.white.opacity(0.75))
                }
            }
            Spacer()
            if let item {
                Button { accounts.toggleEnabled(item.id) } label: {
                    Image(systemName: on ? "checkmark" : "minus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(on ? Palette.accent : .white)
                        .frame(width: 25, height: 25)
                        .background(on ? Color.white : Color.black.opacity(0.25), in: Circle())
                }.buttonStyle(PlainButtonStyle())
                Button { accounts.remove(item.id) } label: {
                    Image(systemName: "trash").font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.75))
                }.buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(
            LinearGradient(colors: PlatformPalette.gradient(code),
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .saturation(on ? 1.0 : 0.25)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            if let item { accounts.makeActive(item.id) }
            else { onLogin(code) }
        }
    }
}
