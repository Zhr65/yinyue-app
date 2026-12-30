import Foundation
import SwiftUI
import UIKit

/// 设置页：TuneFree 分组外观 + Coda 多平台多账号登录机制（切换 / 启用关闭 / 有效性 / 导入导出）。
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
            Form {
                Section {
                    ForEach(Array(accounts.order.enumerated()), id: \.offset) { _, code in
                        accountGroup(code)
                    }
                } header: {
                    Text("账号管理")
                }

                Section {
                    Button { onLogin(firstUnsigned()) } label: {
                        Label("登录账号", systemImage: "person.badge.plus")
                            .foregroundStyle(Palette.accent)
                    }
                    Button {
                        do {
                            UIPasteboard.general.string = try accounts.exportLoginData()
                            copied = true
                            message = "登录数据已复制到剪贴板"
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copied = false }
                        } catch { message = error.localizedDescription }
                    } label: {
                        Label(copied ? "已复制到剪贴板" : "导出登录数据到剪贴板",
                              systemImage: "square.and.arrow.up")
                            .foregroundStyle(Palette.accent)
                    }
                    Button {
                        do {
                            let n = try accounts.importLoginData(UIPasteboard.general.string ?? "")
                            message = n > 0 ? "已导入 \(n) 个账号，可在列表中启用" : "当前账号已登录，无需重复导入"
                        } catch { message = error.localizedDescription }
                    } label: {
                        Label("从剪贴板导入登录数据", systemImage: "square.and.arrow.down")
                            .foregroundStyle(Palette.accent)
                    }
                    if !message.isEmpty {
                        Text(message).font(TypeRole.caption).foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("轻点卡片启用或切换平台账号；登录数据遵循 Coda 格式，Cookie 只保存在本机，播放直接走你的网络。")
                }

                Section {
                    Toggle("动态流体背景", isOn: $player.experimental.fluidBackground)
                    Toggle("动态歌曲封面", isOn: $player.experimental.dynamicArtwork)
                    Toggle("音乐节奏响应", isOn: $player.experimental.rhythmReactive)
                    Toggle("液态玻璃导航", isOn: $player.experimental.liquidGlassChrome)
                } header: {
                    Text("实验性功能 · Beta")
                } footer: {
                    Text("实验性视觉效果可能会增加设备耗电与发热。")
                }

                Section {
                    HStack {
                        Text("外观").foregroundStyle(.white)
                        Spacer()
                        Text("锦红流光").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("音源").foregroundStyle(.white)
                        Spacer()
                        Text("网易云 / QQ / 酷我").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("关于").foregroundStyle(.white)
                        Spacer()
                        Text("0.1.0").foregroundStyle(.secondary)
                    }
                } header: {
                    Text("偏好")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.ink.ignoresSafeArea())
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        Button("校验") {
                            Task { await accounts.refreshMemberships() }
                        }.foregroundStyle(Palette.accent)
                        Button("完成") { dismiss() }.foregroundStyle(Palette.accent)
                    }
                }
            }
            .task { await accounts.refreshMemberships() }
        }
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
