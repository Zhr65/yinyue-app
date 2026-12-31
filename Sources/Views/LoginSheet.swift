import Foundation
import SwiftUI
import UIKit
import CoreImage

/// 扫码登录 Sheet（白色二维码框 + 平台切换 + 状态提示）：白色 208×208 二维码框 + 平台切换 + 状态提示。
@MainActor
struct LoginSheet: View {
    @EnvironmentObject var accounts: AccountStore
    @Environment(\.dismiss) private var dismiss
    @State private var provider: String
    @State private var qqChannel = "qqmusic"
    @State private var qrImage: UIImage?
    @State private var qrData: String?
    @State private var unikey: String = ""
    @State private var state: String = "正在获取二维码…"
    @State private var success = false
    @State private var pollTask: Task<Void, Never>?

    init(initial provider: String = "wy") {
        _provider = State(initialValue: (provider == "wy" || provider == "qq") ? provider : "wy")
    }

    private var providers: [String] { ["wy", "qq"] }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                RadialGradient(colors: [PlatformPalette.gradient(provider).first!.opacity(0.20), .clear],
                               center: .top, startRadius: 0, endRadius: 360)
                    .ignoresSafeArea()
                VStack(spacing: 20) {
                    Picker("平台", selection: $provider) {
                        ForEach(providers, id: \.self) { Text(PlatformPalette.name($0)).tag($0) }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal, 20)
                    .disabled(success)

                    if provider == "qq" {
                        Picker("扫码方式", selection: $qqChannel) {
                            Text("QQ 音乐 App").tag("qqmusic")
                            Text("手机 QQ").tag("qq")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal, 20)
                        .disabled(success)
                    }

                    Text(provider == "qq"
                         ? (qqChannel == "qqmusic" ? "请用 QQ 音乐 App 扫一扫（微信/系统扫一扫无法识别）" : "请用手机 QQ 扫一扫")
                         : "请用\(PlatformPalette.name(provider)) App 扫一扫")
                        .font(TypeRole.caption).foregroundStyle(.secondary)

                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.white)
                            .frame(width: 208, height: 208)
                            .shadow(color: .black.opacity(0.14), radius: 12, y: 4)
                        if let img = qrImage {
                            Image(uiImage: img).resizable().interpolation(.none)
                                .frame(width: 180, height: 180)
                        } else if let data = qrData {
                            QRCodeView(text: data).frame(width: 180, height: 180)
                        } else {
                            ProgressView().tint(.gray)
                        }
                    }

                    HStack(spacing: 6) {
                        if success { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                        Text(state).font(TypeRole.caption).foregroundStyle(success ? .green : .secondary)
                    }
                    .multilineTextAlignment(.center)

                    Button("刷新二维码") { start() }
                        .font(TypeRole.caption.weight(.semibold)).foregroundStyle(Palette.accent)
                        .disabled(success)
                }
                .padding()
            }
            .navigationTitle("登录账号")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }.foregroundStyle(Palette.accent)
                }
            }
        }
        .task { start() }
        .onDisappear { pollTask?.cancel() }
        .onChange(of: provider) { _ in start() }
        .onChange(of: qqChannel) { _ in start() }
    }

    private func start() {
        pollTask?.cancel()
        qrImage = nil; qrData = nil; unikey = ""; success = false
        state = "正在获取二维码…"
        pollTask = Task {
            do {
                if provider == "wy" {
                    let key = try await MusicSources.neteaseQRKey()
                    guard !key.isEmpty else { throw SourceError.unavailable("网易云") }
                    unikey = key
                    qrData = "https://music.163.com/login?codekey=\(key)"
                    state = "请用网易云音乐 App 扫一扫登录"
                    while !Task.isCancelled {
                        try await Task.sleep(nanoseconds: 1_500_000_000)
                        let r = try await MusicSources.neteaseQRCheck(key)
                        if r.code == 803 {
                            let dict = parseCookies(r.cookie)
                            let profile = await neteaseProfile(dict)
                            let uid = profile.uid.isEmpty ? "0" : profile.uid
                            let nick = profile.nickname.isEmpty ? (r.nickname.isEmpty ? "网易云用户" : r.nickname) : profile.nickname
                            let item = MusicAccount(id: "wy:\(uid)", provider: "wy", userID: uid,
                                                    nickname: nick, avatarURL: profile.avatar,
                                                    credentials: dict, membership: profile.vip)
                            accounts.save(item)
                            state = "登录成功 · \(nick)"; success = true
                            try await Task.sleep(nanoseconds: 800_000_000)
                            if !Task.isCancelled { dismiss() }
                            return
                        } else if r.code == 800 { state = "二维码已失效，请点击刷新"; return }
                        else if r.code == 802 { state = "已扫码，请在手机上确认" }
                    }
                } else if provider == "qq" && qqChannel == "qqmusic" {
                    let qr = try await QQMusicAppLogin.createQR()
                    qrImage = UIImage(data: qr.image)
                    state = "正在连接 QQ 音乐…"
                    let result = try await QQMusicAppLogin.wait(qr, onSubscribed: {
                        state = "请用 QQ 音乐 App 扫一扫"
                    }, onScanned: {
                        state = "已扫码，请在 QQ 音乐 App 中确认"
                    })
                    let uin = AccountStore.qqAccountID(from: result.cookies)
                    let prof = await qqProfile(cookies: result.cookies, uin: uin)
                    let nick = prof.nickname.isEmpty
                        ? (result.nickname.isEmpty ? "QQ 音乐用户" : result.nickname) : prof.nickname
                    let item = MusicAccount(id: "qq:\(uin)", provider: "qq", userID: uin,
                                            nickname: nick, avatarURL: prof.avatar,
                                            credentials: result.cookies, membership: prof.vip)
                    accounts.save(item)
                    state = "登录成功 · \(nick)"; success = true
                    try await Task.sleep(nanoseconds: 800_000_000)
                    if !Task.isCancelled { dismiss() }
                    return
                } else if provider == "qq" {
                    let (data, sig, cookies) = try await qqCreateQR()
                    qrImage = UIImage(data: data)
                    state = "请用手机 QQ 扫一扫登录"
                    var jar = cookies
                    while !Task.isCancelled {
                        try await Task.sleep(nanoseconds: 2_000_000_000)
                        let r = try await qqPollQR(sig, loginSig: jar["pt_login_sig"] ?? "")
                        jar.merge(r.cookies) { _, new in new }
                        if r.code == "66" { continue }
                        if r.code == "67" { state = "已扫码，请在手机上确认"; continue }
                        if r.code == "65" || r.code == "68" { state = "二维码已失效，请刷新"; return }
                        if r.code == "0" {
                            guard let redirect = r.redirect, !redirect.isEmpty else {
                                state = "扫码已确认，但未取得跳转地址"; return
                            }
                            state = "正在完成 QQ 音乐授权…"
                            let finalCookies = try await qqOAuth(redirectURL: redirect, jar: jar)
                            let uin = AccountStore.qqAccountID(from: finalCookies)
                            let prof = await qqProfile(cookies: finalCookies, uin: uin)
                            let nick = prof.nickname.isEmpty
                                ? (r.nickname.isEmpty ? "QQ 用户" : r.nickname) : prof.nickname
                            let item = MusicAccount(id: "qq:\(uin)", provider: "qq", userID: uin,
                                                    nickname: nick, avatarURL: prof.avatar,
                                                    credentials: finalCookies, membership: prof.vip)
                            accounts.save(item)
                            state = "登录成功 · \(nick)"; success = true
                            try await Task.sleep(nanoseconds: 800_000_000)
                            if !Task.isCancelled { dismiss() }
                            return
                        }
                    }
                } else {
                    state = "请使用网易云或 QQ 扫码登录"
                }
            } catch is CancellationError { return }
            catch { state = "\(error.localizedDescription)" }
        }
    }

    // QQ 扫码协议（ptlogin2/ptqrshow/ptqrlogin）
    private func qqCreateQR() async throws -> (Data, String, [String: String]) {
        let ua = MusicSources.ua
        var jar = [String: String]()
        func fetch(_ url: String, referer: String) async throws -> (Data, [String: String]) {
            var req = URLRequest(url: URL(string: url)!)
            req.setValue(ua, forHTTPHeaderField: "User-Agent")
            req.setValue(referer, forHTTPHeaderField: "Referer")
            let (data, resp) = try await URLSession.shared.data(for: req)
            let setCookie = (resp as? HTTPURLResponse)?.value(forHTTPHeaderField: "Set-Cookie") ?? ""
            jar.merge(parseCookies(setCookie)) { _, n in n }
            return (data, parseCookies(setCookie))
        }
        _ = try? await fetch("https://xui.ptlogin2.qq.com/cgi-bin/xlogin?appid=716027609&daid=383&style=33&s_url=https%3A%2F%2Fgraph.qq.com%2Foauth2.0%2Flogin_jump&pt_3rd_aid=100497308&theme=2", referer: "https://xui.ptlogin2.qq.com/")
        let t = String(format: "%.6f", Double.random(in: 0...1))
        let (data, _) = try await fetch("https://ssl.ptlogin2.qq.com/ptqrshow?appid=716027609&e=2&l=M&s=3&d=72&v=4&t=\(t)&daid=383&pt_3rd_aid=100497308", referer: "https://xui.ptlogin2.qq.com/")
        guard let sig = jar["qrsig"], !sig.isEmpty else { throw SourceError.unavailable("QQ 二维码") }
        return (data, sig, jar)
    }

    private func qqPollQR(_ sig: String, loginSig: String) async throws -> (code: String, nickname: String, redirect: String?, cookies: [String: String]) {
        let hash = hash33(sig)
        let url = "https://ssl.ptlogin2.qq.com/ptqrlogin?u1=https://graph.qq.com/oauth2.0/login_jump&ptqrtoken=\(hash)&ptredirect=0&h=1&t=1&g=1&from_ui=1&ptlang=2052&action=0-0-\(Int(Date().timeIntervalSince1970 * 1000))&js_ver=22080914&js_type=1&login_sig=\(loginSig)&pt_uistyle=40&aid=716027609&daid=383&pt_3rd_aid=100497308&o1vId=49283d5cbb01a744d46314da4608d929"
        var req = URLRequest(url: URL(string: url)!)
        req.setValue(MusicSources.ua, forHTTPHeaderField: "User-Agent")
        req.setValue("https://xui.ptlogin2.qq.com/", forHTTPHeaderField: "Referer")
        req.setValue("qrsig=\(sig); pt_login_sig=\(loginSig)", forHTTPHeaderField: "Cookie")
        let (data, resp) = try await URLSession.shared.data(for: req)
        let text = String(data: data, encoding: .utf8) ?? ""
        let parts = parsePTUI(text)
        let cookies = parseCookies((resp as? HTTPURLResponse)?.value(forHTTPHeaderField: "Set-Cookie") ?? "")
        return (parts.code, parts.nickname, parts.redirect, cookies)
    }

    private func parsePTUI(_ text: String) -> (code: String, nickname: String, redirect: String?) {
        guard let open = text.firstIndex(of: "("), let close = text.lastIndex(of: ")") else { return ("", "", nil) }
        let inner = String(text[text.index(after: open)..<close])
        let pat = "'((?:\\\\.|[^'\\\\])*)'|\"((?:\\\\.|[^\"\\\\])*)\""
        let parts = (try? NSRegularExpression(pattern: pat))?.matches(in: inner, range: NSRange(inner.startIndex..., in: inner))
            .compactMap { m -> String? in
                let r = m.range(at: 1).location != NSNotFound ? m.range(at: 1) : m.range(at: 2)
                return Range(r, in: inner).map { String(inner[$0]) }
            } ?? []
        guard parts.count >= 5 else { return ("", "", nil) }
        let redirect = parts.count > 2 ? parts[2] : nil
        return (parts[0], parts.last ?? "", redirect)
    }

    /// 网易云登录成功后读取账号资料（eapi /nuser/account/get + 会员信息）。
    private func neteaseProfile(_ cookies: [String: String]) async -> (uid: String, nickname: String, avatar: String, vip: String) {
        func eapiGet(_ path: String, _ payload: [String: Any]) async -> [String: Any] {
            let params = NeteaseCrypto.eapi(path, payload)
            var req = URLRequest(url: URL(string: "https://music.163.com\(path)")!)
            req.httpMethod = "POST"
            req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            req.setValue("https://music.163.com/", forHTTPHeaderField: "Referer")
            req.setValue(cookies.map { "\($0.key)=\($0.value)" }.joined(separator: "; "),
                         forHTTPHeaderField: "Cookie")
            req.httpBody = Data("params=\(params)".utf8)
            guard let (data, _) = try? await URLSession.shared.data(for: req) else { return [:] }
            return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        }
        let account = await eapiGet("/api/w/nuser/account/get", [:])
        let p = account["profile"] as? [String: Any]
        let uid = (p?["userId"] as? NSNumber)?.stringValue ?? ""
        let nick = (p?["nickname"] as? String) ?? ""
        let avatar = (p?["avatarUrl"] as? String) ?? ""
        var vip = ""
        if !uid.isEmpty {
            let info = await eapiGet("/api/music-vip-membership/client/vip/info", ["userId": Int(uid) ?? 0])
            if let v = (info["data"] as? [String: Any])?["vipType"] as? NSNumber, v.intValue > 0 {
                vip = "黑胶 VIP"
            }
        }
        return (uid, nick, avatar, vip)
    }

    /// QQ 音乐登录成功后读取昵称与头像（musicu GetLoginUserInfo + QQ 头像兜底）。
    private func qqProfile(cookies: [String: String], uin: String) async -> (nickname: String, avatar: String, vip: String) {
        guard !uin.isEmpty, uin != "0" else { return ("", "", "") }
        let payload: [String: Any] = [
            "comm": ["ct": 24, "cv": 0, "uin": Int(uin) ?? 0, "format": "json"],
            "req_0": ["module": "music.UserInfo.userInfoServer", "method": "GetLoginUserInfo", "param": [:]],
        ]
        var comps = URLComponents(string: "https://u.y.qq.com/cgi-bin/musicu.fcg")!
        comps.queryItems = [URLQueryItem(name: "format", value: "json"),
                            URLQueryItem(name: "data", value: String(data: (try? JSONSerialization.data(withJSONObject: payload)) ?? Data(), encoding: .utf8) ?? "")]
        var req = URLRequest(url: comps.url!)
        req.setValue(MusicSources.ua, forHTTPHeaderField: "User-Agent")
        req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
        req.setValue(AccountStore.qqCookieHeader(cookies), forHTTPHeaderField: "Cookie")
        var nick = "", avatar = ""
        if let (data, _) = try? await URLSession.shared.data(for: req),
           let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           let rpc = json["req_0"] as? [String: Any], (rpc["code"] as? Int) == 0,
           let i = rpc["data"] as? [String: Any] {
            nick = (i["nick"] as? String) ?? (i["nickname"] as? String) ?? ""
            avatar = (i["imgurl"] as? String) ?? (i["logo"] as? String) ?? ""
        }
        if avatar.isEmpty { avatar = "https://q.qlogo.cn/headimg_dl?dst_uin=\(uin)&spec=640" }
        return (nick, avatar, "")
    }

    /// QQ 扫码确认后的授权链路：check_sig 跳转 → graph OAuth 换 code → musicu QQLogin 换 musickey。
    private func qqOAuth(redirectURL: String, jar: [String: String]) async throws -> [String: String] {
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.httpCookieAcceptPolicy = .never
        config.timeoutIntervalForRequest = 20
        let session = URLSession(configuration: config, delegate: NoRedirectDelegate(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }

        var cookies = jar
        var graphCookies = [String: String]()

        func cookieHeader(_ dict: [String: String]) -> String {
            dict.map { "\($0.key)=\($0.value)" }.joined(separator: "; ")
        }
        func encodeForm(_ fields: [String: String]) -> String {
            let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
            func esc(_ s: String) -> String {
                s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
            }
            return fields.map { "\(esc($0.key))=\(esc($0.value))" }.joined(separator: "&")
        }
        func send(_ url: URL, method: String = "GET", headers: [String: String],
                  form: [String: String]? = nil, json: [String: Any]? = nil,
                  cookieJar: [String: String]) async throws -> (Data, HTTPURLResponse, [String: String]) {
            var req = URLRequest(url: url)
            req.httpMethod = method
            req.setValue(MusicSources.ua, forHTTPHeaderField: "User-Agent")
            headers.forEach { req.setValue($0.value, forHTTPHeaderField: $0.key) }
            if !cookieJar.isEmpty { req.setValue(cookieHeader(cookieJar), forHTTPHeaderField: "Cookie") }
            if let form {
                req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
                req.httpBody = Data(encodeForm(form).utf8)
            }
            if let json {
                req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                req.httpBody = try JSONSerialization.data(withJSONObject: json)
            }
            let (data, resp) = try await session.data(for: req)
            guard let http = resp as? HTTPURLResponse else { throw SourceError.unavailable("QQ 登录") }
            let setc = parseCookies(http.value(forHTTPHeaderField: "Set-Cookie") ?? "")
            return (data, http, setc)
        }

        // 1. 跟随 check_sig / oauth2.0/login_jump 的 302，收集 graph.qq.com 的 p_skey
        var current = redirectURL
        for _ in 0..<6 {
            guard let url = URL(string: current) else { break }
            let (_, http, setc) = try await send(url,
                headers: ["Referer": "https://xui.ptlogin2.qq.com/"],
                cookieJar: cookies)
            cookies.merge(setc) { _, n in n }
            if (url.host ?? "").contains("graph.qq.com") { graphCookies.merge(setc) { _, n in n } }
            guard (300..<400).contains(http.statusCode),
                  let loc = http.value(forHTTPHeaderField: "Location"),
                  let next = URL(string: loc, relativeTo: url)?.absoluteURL else { break }
            current = next.absoluteString
        }

        let graphKey = graphCookies["p_skey"] ?? graphCookies["skey"] ?? cookies["p_skey"] ?? cookies["skey"] ?? ""
        guard !graphKey.isEmpty else { throw SourceError.unavailable("QQ 授权会话") }

        // 2. graph OAuth authorize 换 code
        let authURL = URL(string: "https://graph.qq.com/oauth2.0/authorize")!
        let fields: [String: String] = [
            "response_type": "code", "client_id": "100497308",
            "redirect_uri": "https://y.qq.com/portal/wx_redirect.html?login_type=1&surl=https://y.qq.com/",
            "scope": "all", "state": "state", "switch": "", "from_ptlogin": "1",
            "src": "1", "update_auth": "1", "openapi": "80901010_1030",
            "g_tk": "\(hash5381(graphKey))",
            "auth_time": "\(Int(Date().timeIntervalSince1970 * 1000))",
            "ui": "DFEC5395-9E69-4D3E-96A6-300BB770874D",
        ]
        let authJar = cookies.merging(graphCookies) { _, n in n }
        let (_, authHttp, authSetc) = try await send(authURL, method: "POST",
            headers: ["Referer": "https://graph.qq.com/"], form: fields, cookieJar: authJar)
        cookies.merge(authSetc) { _, n in n }
        guard (300..<400).contains(authHttp.statusCode),
              let loc = authHttp.value(forHTTPHeaderField: "Location"),
              let callback = URL(string: loc, relativeTo: authURL)?.absoluteURL else {
            throw SourceError.unavailable("QQ 授权")
        }
        let code = URLComponents(url: callback, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value ?? ""
        guard !code.isEmpty else { throw SourceError.unavailable("QQ 授权 code") }

        // 3. musicu QQLogin 换 musickey
        let loginURL = URL(string: "https://u.y.qq.com/cgi-bin/musicu.fcg")!
        let body: [String: Any] = [
            "comm": ["g_tk": 5381, "platform": "yqq", "ct": 24, "cv": 0],
            "req": ["module": "QQConnectLogin.LoginServer", "method": "QQLogin", "param": ["code": code]],
        ]
        let (loginData, loginHttp, loginSetc) = try await send(loginURL, method: "POST",
            headers: ["Referer": "https://y.qq.com/", "Origin": "https://y.qq.com"],
            json: body, cookieJar: cookies)
        guard (200..<300).contains(loginHttp.statusCode) else { throw SourceError.unavailable("QQ 音乐登录") }
        cookies.merge(loginSetc) { _, n in n }
        let jsonObject = (try? JSONSerialization.jsonObject(with: loginData)) as? [String: Any]
        let req = jsonObject?["req"] as? [String: Any]
        if let c = jsonObject?["code"] as? Int, c != 0 { throw SourceError.unavailable("QQ 登录拒绝 \(c)") }
        if let c = req?["code"] as? Int, c != 0 { throw SourceError.unavailable("QQ 凭证换取失败 \(c)") }
        if let d = req?["data"] as? [String: Any] {
            if let key = d["musickey"] as? String, !key.isEmpty {
                cookies["musickey"] = key
                cookies["qm_keyst"] = key
                cookies["qqmusic_key"] = key
            }
            if let exact = d["str_musicid"] as? String, !exact.isEmpty {
                cookies["uin"] = exact
            } else if let musicID = d["musicid"] as? NSNumber, musicID.int64Value > 0 {
                cookies["uin"] = musicID.stringValue
            } else if let musicID = d["musicid"] as? String, !musicID.isEmpty {
                cookies["uin"] = musicID
            }
            if let encrypted = d["encryptUin"] as? String, !encrypted.isEmpty { cookies["encryptUin"] = encrypted }
            if let loginType = d["loginType"] as? Int { cookies["music_login_type"] = String(loginType) }
            for key in ["openid", "unionid", "refresh_token", "refresh_key", "musickeyCreateTime", "keyExpiresIn"] {
                if let v = d[key] as? String, !v.isEmpty { cookies[key] = v }
                else if let v = d[key] as? NSNumber { cookies[key] = v.stringValue }
            }
        }
        guard cookies["musickey"] != nil || cookies["qm_keyst"] != nil || cookies["qqmusic_key"] != nil else {
            throw SourceError.unavailable("QQ 音乐登录凭证")
        }
        return cookies
    }

    /// g_tk = hash5381(Key)：h = 33*h + c，最后 & 0x7fffffff。
    private func hash5381(_ s: String) -> Int {
        var h = 5381
        for u in s.utf16 {
            h = (h << 5) &+ h &+ Int(u)
        }
        return h & 0x7fffffff
    }

    /// QQ ptqrtoken：h = (h << 5) + h + c，循环 32 位后取低 31 位。
    private func hash33(_ s: String) -> Int {
        var e = 0
        for u in s.utf16 {
            e = (e << 5) & 0xFFFFFFFF
            e = (e + Int(u)) & 0xFFFFFFFF
        }
        return e & 0x7fffffff
    }
}

/// 真实二维码（CoreImage CIQRCodeGenerator，iOS 原生）。
@MainActor
struct QRCodeView: View {
    let text: String
    var body: some View {
        Image(uiImage: generateQR(text))
            .resizable()
            .interpolation(.none)
            .scaledToFit()
    }

    private func generateQR(_ string: String) -> UIImage {
        let data = Data(string.utf8)
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return UIImage() }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let ci = filter.outputImage else { return UIImage() }
        let scale = 10.0
        let scaled = ci.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        // UIImage(ciImage:) 在 SwiftUI 里可能显示为空白；先渲染成 CGImage。
        let context = CIContext(options: nil)
        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return UIImage() }
        return UIImage(cgImage: cg)
    }
}


/// 拦截 302，让 URLSession 把 Location 交给调用方解析。
final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
