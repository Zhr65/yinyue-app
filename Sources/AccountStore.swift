import Foundation

/// 多平台账号（对齐 Coda MusicAccountManager 的账号模型与登录数据格式）。
struct MusicAccount: Codable, Identifiable, Hashable {
    let id: String              // "wy:123456" / "qq:987654"
    let provider: String        // wy / qq / kw / qs / bd
    let userID: String
    var nickname: String
    var avatarURL: String = ""
    var credentials: [String: String] = [:]
    var membership: String = ""
    var enabled: Bool = true
}

/// 与 Coda 互通的登录数据传输格式（format=coda-login, version=1）。
struct LoginTransfer: Codable {
    let format: String
    let version: Int
    let accounts: [MusicAccount]
}

enum LoginTransferError: LocalizedError {
    case empty, invalid

    var errorDescription: String? {
        switch self {
        case .empty: return "没有可导出的登录数据，请先登录账号。"
        case .invalid: return "剪贴板中没有有效的登录数据，或数据版本不受支持。"
        }
    }
}

/// 多平台账号管理：多账号、启用/关闭、平台顺序、有效性校验、Coda 格式导入导出。
/// 登录 Cookie 只保存在本机 UserDefaults，播放请求由用户设备直连平台。
@MainActor
final class AccountStore: ObservableObject {
    @Published var accounts: [MusicAccount] = []
    @Published var order: [String] = ["wy", "qq", "kw", "qs", "bd"]
    @Published private(set) var validity: [String: String] = [:]
    private let prefs = UserDefaults.standard
    private let key = "music.savedAccounts.v1"
    private let orderKey = "music.providerOrder.v1"

    init() {
        if let data = prefs.data(forKey: key),
           let saved = try? JSONDecoder().decode([MusicAccount].self, from: data) {
            accounts = saved
        }
        if let saved = prefs.stringArray(forKey: orderKey), !saved.isEmpty {
            order = saved
        }
    }

    var cookiesByProvider: [String: [String: String]] {
        var out = [String: [String: String]]()
        for a in accounts where a.enabled && !a.credentials.isEmpty {
            out[a.provider] = a.credentials
        }
        return out
    }

    func account(_ provider: String) -> MusicAccount? {
        accounts.first { $0.provider == provider && $0.enabled }
    }

    func accounts(of provider: String) -> [MusicAccount] {
        accounts.filter { $0.provider == provider }
    }

    func isLoggedIn(_ provider: String) -> Bool {
        guard let a = account(provider) else { return false }
        return Self.hasCredential(a)
    }

    static func hasCredential(_ a: MusicAccount) -> Bool {
        switch a.provider {
        case "wy": return !(a.credentials["MUSIC_U"] ?? "").isEmpty
        case "qq": return !loginKey(of: a.credentials).isEmpty
        case "kw": return !(a.credentials["token"] ?? "").isEmpty
        case "qs": return !(a.credentials["sessionid"] ?? "").isEmpty
        case "bd": return !(a.credentials["userid"] ?? "").isEmpty
        default: return !a.credentials.isEmpty
        }
    }

    /// QQ 登录凭证（对齐 QQMusicAuth.loginKey 优先级）。
    static func loginKey(of cookies: [String: String]) -> String {
        for k in ["qm_keyst", "qqmusic_key", "music_key", "wxskey", "musickey", "p_skey", "skey"] {
            if let v = cookies[k], !v.isEmpty { return v }
        }
        return ""
    }

    /// QQ 发往 u.y.qq.com 的 Cookie 串（对齐 QQMusicAuth.cookieHeader 顺序）。
    static func qqCookieHeader(_ cookies: [String: String]) -> String {
        let order = ["uin", "wxuin", "p_uin", "wxopenid",
                     "qm_keyst", "qqmusic_key", "music_key", "wxskey", "wx_skey",
                     "musickey", "p_skey", "skey", "pt4_token"]
        return order.compactMap { k in
            guard let v = cookies[k], !v.isEmpty else { return nil }
            return "\(k)=\(v)"
        }.joined(separator: "; ")
    }

    static func normalizedUIN(_ raw: String) -> String {
        let v = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return v.hasPrefix("o") ? String(v.dropFirst()) : v
    }

    static func qqAccountID(from cookies: [String: String]) -> String {
        for k in ["str_musicid", "qqmusic_uin", "uin", "wxuin", "pt2gguin"] {
            if let v = cookies[k], !v.isEmpty, v != "0", v != "o0" {
                return normalizedUIN(v)
            }
        }
        return "0"
    }

    @discardableResult
    func save(_ account: MusicAccount) -> Bool {
        guard !account.userID.isEmpty, account.userID != "0" else { return false }
        accounts.removeAll { $0.id == account.id }
        accounts.append(account)
        return persist()
    }

    func remove(_ id: String) {
        accounts.removeAll { $0.id == id }
        validity.removeValue(forKey: id)
        _ = persist()
    }

    func toggleEnabled(_ id: String) {
        if let i = accounts.firstIndex(where: { $0.id == id }) {
            accounts[i].enabled.toggle()
            _ = persist()
        }
    }

    /// 把某个账号设为该平台的启用账号，同时关闭同平台其他账号。
    func makeActive(_ id: String) {
        guard let target = accounts.first(where: { $0.id == id }) else { return }
        for i in 0..<accounts.count where accounts[i].provider == target.provider {
            accounts[i].enabled = (accounts[i].id == id)
        }
        _ = persist()
    }

    func setOrder(_ providers: [String]) {
        order = providers
        prefs.set(providers, forKey: orderKey)
    }

    func exportLoginData() throws -> String {
        guard !accounts.isEmpty else { throw LoginTransferError.empty }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(
            LoginTransfer(format: "coda-login", version: 1, accounts: accounts))
        return String(decoding: data, as: UTF8.self)
    }

    @discardableResult
    func importLoginData(_ text: String) throws -> Int {
        guard text.utf8.count <= 5_000_000,
              let data = text.data(using: .utf8),
              let transfer = try? JSONDecoder().decode(LoginTransfer.self, from: data),
              transfer.format == "coda-login", transfer.version == 1,
              !transfer.accounts.isEmpty, transfer.accounts.count <= 100 else {
            throw LoginTransferError.invalid
        }
        var seen = Set<String>()
        for item in transfer.accounts {
            guard !item.userID.isEmpty, item.userID != "0",
                  item.id == "\(item.provider):\(item.userID)",
                  seen.insert(item.id).inserted else { throw LoginTransferError.invalid }
            switch item.provider {
            case "wy":
                guard Int(item.userID).map({ $0 > 0 }) == true,
                      !(item.credentials["MUSIC_U"] ?? "").isEmpty else { throw LoginTransferError.invalid }
            case "qq":
                guard Self.qqAccountID(from: item.credentials) == item.userID,
                      !item.credentials.isEmpty else { throw LoginTransferError.invalid }
            case "qs":
                guard item.credentials["userid"] == item.userID else { throw LoginTransferError.invalid }
            case "bd":
                guard item.credentials["userid"] == item.userID else { throw LoginTransferError.invalid }
            case "kw":
                let uid = (item.credentials["userid"] ?? item.credentials["user_id"] ?? "")
                    .filter { $0.isNumber }
                guard uid == item.userID, !(item.credentials["token"] ?? "").isEmpty else {
                    throw LoginTransferError.invalid
                }
            default: break
            }
        }
        let incoming = Set(transfer.accounts.map { $0.id })
        accounts.removeAll { incoming.contains($0.id) }
        accounts.append(contentsOf: transfer.accounts)
        _ = persist()
        return transfer.accounts.count
    }

    /// 校验已保存账号的凭据有效性（网易云 eapi / QQ musicu）。
    func checkValidity(_ item: MusicAccount) async {
        validity[item.id] = "验证中"
        do {
            switch item.provider {
            case "wy":
                guard let uid = Int(item.userID) else { validity[item.id] = "失效"; return }
                let enc = NeteaseCrypto.eapi("/api/w/nuser/account/get", ["userId": uid])
                var req = URLRequest(url: URL(string: "https://music.163.com/eapi/w/nuser/account/get")!)
                req.httpMethod = "POST"
                req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
                req.setValue("https://music.163.com/", forHTTPHeaderField: "Referer")
                req.httpBody = Data("params=\(enc)".utf8)
                let (data, _) = try await URLSession.shared.data(for: req)
                let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
                let code = (json["code"] as? NSNumber)?.intValue ?? -1
                let profile = json["profile"] as? [String: Any]
                let gotID = (profile?["userId"] as? NSNumber)?.stringValue ?? ""
                validity[item.id] = (code == 200 && gotID == item.userID) ? "有效" : "失效"
            case "qq":
                let payload: [String: Any] = [
                    "comm": ["ct": 24, "cv": 0, "uin": Int(item.userID) ?? 0, "format": "json"],
                    "req_0": ["module": "VipLogin.VipLoginInter", "method": "vip_login_base", "param": [:]],
                ]
                let body = try JSONSerialization.data(withJSONObject: payload)
                var comps = URLComponents(string: "https://u.y.qq.com/cgi-bin/musicu.fcg")!
                comps.queryItems = [URLQueryItem(name: "format", value: "json"),
                                    URLQueryItem(name: "data", value: String(data: body, encoding: .utf8) ?? "")]
                var req = URLRequest(url: comps.url!)
                req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
                req.setValue("https://y.qq.com/", forHTTPHeaderField: "Referer")
                req.setValue(Self.qqCookieHeader(item.credentials), forHTTPHeaderField: "Cookie")
                let (data, _) = try await URLSession.shared.data(for: req)
                let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
                let ret = (json["req_0"] as? [String: Any])?["ret"] as? NSNumber
                validity[item.id] = (ret?.intValue == 0) ? "有效" : "失效"
            default:
                validity[item.id] = Self.hasCredential(item) ? "有效" : "失效"
            }
        } catch is CancellationError {
            validity.removeValue(forKey: item.id)
        } catch {
            validity[item.id] = "暂无法验证"
        }
    }

    func refreshMemberships() async {
        for item in accounts where Self.hasCredential(item) {
            await checkValidity(item)
        }
    }

    private func persist() -> Bool {
        guard let data = try? JSONEncoder().encode(accounts) else { return false }
        prefs.set(data, forKey: key)
        return true
    }
}

/// 把 Set-Cookie 解析成字典；兼容逗号分隔与分号分隔。
func parseCookies(_ raw: String) -> [String: String] {
    var out = [String: String]()
    for part in raw.split(separator: ",") {
        let first = part.split(separator: ";").first.map(String.init) ?? ""
        guard let eq = first.firstIndex(of: "="),
              eq != first.startIndex,
              first.index(after: eq) <= first.endIndex else { continue }
        let k = String(first[..<eq]).trimmingCharacters(in: .whitespaces)
        let v = String(first[first.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
        if !k.isEmpty { out[k] = v }
    }
    return out
}
