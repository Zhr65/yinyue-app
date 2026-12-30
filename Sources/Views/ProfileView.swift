import Foundation
import SwiftUI
import UIKit

/// TuneFree「我的」页：统计卡 + 音乐平台行 + 偏好卡片。
/// 账号管理（Coda 多平台多账号 / Cookie 导入导出）从「偏好 → 账号管理」进入。
@MainActor
struct ProfileView: View {
    @ObservedObject var player: PlayerService
    @ObservedObject var accounts: AccountStore
    var onSettings: () -> Void
    var onLogin: (String) -> Void

    private let providers = ["wy", "qq", "kw"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("我的").font(TypeRole.display)
                        Text("平台账号、本地收藏与偏好").font(TypeRole.meta).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(action: onSettings) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 20)).foregroundStyle(Palette.accent)
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.09), in: Circle())
                    }.buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, Palette.S.page)

                statsCard
                platformsSection
                preferencesSection
                Spacer(minLength: 160)
            }
            .padding(.top, 10)
        }
    }

    private var statsCard: some View {
        HStack {
            Spacer()
            VStack(spacing: 5) {
                Text("\(player.liked.count)").font(.system(size: 28, weight: .bold))
                Text("我喜欢的音乐").font(TypeRole.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Rectangle().fill(Palette.hairline).frame(width: 1, height: 44)
            Spacer()
            VStack(spacing: 5) {
                Text("\(player.recent.count)").font(.system(size: 28, weight: .bold))
                Text("最近播放").font(TypeRole.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 18)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.hairline, lineWidth: 0.7))
        .padding(.horizontal, Palette.S.page)
    }

    private var platformsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("音乐平台").font(TypeRole.sectionTitle).padding(.horizontal, Palette.S.page)

            VStack(spacing: 0) {
                ForEach(Array(providers.enumerated()), id: \.offset) { _, code in
                    let on = accounts.isLoggedIn(code)
                    let color = PlatformPalette.tint(code)
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(color.opacity(0.16))
                            Image(systemName: code == "wy" ? "music.note" : "music.note.list")
                                .font(.system(size: 17)).foregroundStyle(color)
                        }.frame(width: 36, height: 36)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(PlatformPalette.name(code)).font(TypeRole.cardTitle)
                            Text(code == "kw"
                                 ? "无需登录，直接可用"
                                 : (on ? (accounts.account(code)?.nickname ?? "已登录") : "未登录 · 点击扫码登录"))
                                .font(TypeRole.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if code == "kw" {
                            Text("可用").font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(Color.white.opacity(0.08), in: Capsule())
                        } else {
                            Button { onLogin(code) } label: {
                                Text(on ? "已登录" : "登录")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14).padding(.vertical, 6)
                                    .background(on ? color.opacity(0.55) : color, in: Capsule())
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .contentShape(Rectangle())
                    .onTapGesture { if code != "kw" { onLogin(code) } }
                }
            }
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.hairline, lineWidth: 0.7))
            .padding(.horizontal, Palette.S.page)

            HStack(spacing: 5) {
                Image(systemName: "lock").font(.system(size: 10)).foregroundStyle(.secondary)
                Text("扫码登录只在本机保存平台 Cookie，播放走你的网络")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, Palette.S.page + 4)
        }
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("偏好").font(TypeRole.sectionTitle).padding(.horizontal, Palette.S.page)

            VStack(spacing: 0) {
                prefRow(icon: "paintpalette", title: "外观", value: "锦红流光", action: onSettings)
                Divider().background(Palette.hairline).padding(.leading, 50)
                prefRow(icon: "shareplay", title: "音源", value: "网易云 / QQ / 酷我", action: onSettings)
                Divider().background(Palette.hairline).padding(.leading, 50)
                prefRow(icon: "info.circle", title: "关于", value: "0.1.0", action: nil)
                Divider().background(Palette.hairline).padding(.leading, 50)
                prefRow(icon: "person.2", title: "账号管理", value: "多平台 · 导入导出", action: onSettings)
            }
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.hairline, lineWidth: 0.7))
            .padding(.horizontal, Palette.S.page)
        }
    }

    private func prefRow(icon: String, title: String, value: String, action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 16)).foregroundStyle(.secondary)
                    .frame(width: 22)
                Text(title).font(TypeRole.cardTitle).foregroundStyle(.white)
                Spacer()
                Text(value).font(TypeRole.caption).foregroundStyle(.secondary)
                if action != nil {
                    Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 13)
            .contentShape(Rectangle())
        }.buttonStyle(PlainButtonStyle())
    }
}
