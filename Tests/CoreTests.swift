import Foundation

/// 纯逻辑单元测试（不依赖 SwiftUI / Apple SDK，可在 Windows Swift 上直接运行）。
/// 覆盖：网易云 weapi/eapi 加密、BigInt 模幂、Cookie 解析、模型编解码。
@MainActor
struct CoreTests {
    static var passed = 0
    static var failed = 0

    static func expect(_ cond: Bool, _ name: String, _ detail: String = "") {
        if cond {
            passed += 1
            print("  PASS  \(name)")
        } else {
            failed += 1
            print("  FAIL  \(name) \(detail)")
        }
    }

    static func runAll() {
        print("[CoreTests]")
        testBigIntModPow()
        testWeapi()
        testEapi()
        testCookies()
        testModels()
        testMultiAccount()
        print("[CoreTests] passed=\(passed) failed=\(failed)")
    }

    /// 校验 2048 位 RSA 无填充幂：base^65537 mod N，与 Python pow 对比。
    static func testBigIntModPow() {
        let modulusHex =
            "e0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424d813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7"
        // 固定 16 字节 secret 的反转，结果固定，可用 Python 交叉验证
        let secret = Array("abcdefghijklmnop".utf8).reversed()
        let got = NeteaseCrypto.rsaNoPaddingForTest(Data(secret))
        expect(got.count == 256, "rsaNoPadding length 256", "got \(got.count)")
        let expected = "d15a1683c992095d0c234c19966605c5c5964911268bbeda8cb8d08d834913e59d53b32358903a121b5fca784c1f5ae44951fd02524df58ecc98e52cc7cf8689b42c2e93ddf05b0592512d87f5960467e2f086c018849d76014d323500e30f13ef4cafbb0cf5a66731a3f1776c75ca35d0062dac70a3e33245afabcf47938487"
        expect(got == expected, "rsaNoPadding matches tf_crypto", "got \(got.prefix(32))…")
        _ = modulusHex
    }

    static func testWeapi() {
        let payload: [String: Any] = ["s": "周杰伦", "type": 1, "limit": 10, "offset": 0]
        let out = NeteaseCrypto.weapi(payload)
        expect(!(out["params"] ?? "").isEmpty, "weapi params non-empty")
        expect((out["encSecKey"] ?? "").count == 256, "weapi encSecKey 256 hex")
        expect(out["params"] != NeteaseCrypto.weapi(payload)["params"], "weapi randomized per call")
    }

    static func testEapi() {
        let a = NeteaseCrypto.eapi("/api/login/qrcode/unikey", ["type": 3])
        let b = NeteaseCrypto.eapi("/api/login/qrcode/unikey", ["type": 3])
        expect(a == b, "eapi deterministic")
        expect(a.hasPrefix("1CA81A97B7BAEB099F29A9B99A25CD6E"), "eapi matches tf_crypto prefix", String(a.prefix(32)))
        expect(a.count % 2 == 0 && a.allSatisfy { "0123456789ABCDEF".contains($0) }, "eapi uppercase hex")
        expect(!a.isEmpty, "eapi non-empty")
    }

    static func testCookies() {
        let d = parseCookies("MUSIC_U=abc123; Expires=Thu, 01 Jan 2027 00:00:00 GMT, __csrf=deadbeef; Path=/")
        expect(d["MUSIC_U"] == "abc123", "parseCookies MUSIC_U", "\(d)")
        expect(d["__csrf"] == "deadbeef", "parseCookies __csrf", "\(d)")
        expect(parseCookies("").isEmpty, "parseCookies empty")
    }

    static func testModels() {
        let t = Track(id: "5257138", source: "wy", name: "屋顶", artists: "周杰伦", album: "精选")
        expect(t.key == "wy:5257138", "Track.key")
        expect(t.subtitle == "周杰伦 · 精选", "Track.subtitle")
        let data = try! JSONEncoder().encode(t)
        let back = try! JSONDecoder().decode(Track.self, from: data)
        expect(back == t, "Track Codable roundtrip")
        let a = Account(provider: "wy", nickname: "测试", cookies: ["MUSIC_U": "x"])
        expect(a.id == "wy", "Account.id")
    }

    static func testMultiAccount() {
        UserDefaults.standard.removeObject(forKey: "music.savedAccounts.v1")
        let store = AccountStore()
        let wy = MusicAccount(id: "wy:123456", provider: "wy", userID: "123456",
                              nickname: "测试用户", credentials: ["MUSIC_U": "token-abc", "__csrf": "csrf"])
        let qq = MusicAccount(id: "qq:987654", provider: "qq", userID: "987654",
                              nickname: "QQ 用户", credentials: ["uin": "987654", "qm_keyst": "key-xyz"])
        expect(store.save(wy), "save wy account")
        expect(store.save(qq), "save qq account")
        expect(store.isLoggedIn("wy") && store.isLoggedIn("qq"), "isLoggedIn both")
        expect(store.cookiesByProvider["wy"]?["MUSIC_U"] == "token-abc", "cookiesByProvider wy")
        expect(AccountStore.qqCookieHeader(qq.credentials) == "uin=987654; qm_keyst=key-xyz",
               "qqCookieHeader order", AccountStore.qqCookieHeader(qq.credentials))
        expect(AccountStore.qqAccountID(from: ["str_musicid": "o987654"]) == "987654",
               "qqAccountID normalizedUIN")

        do {
            let json = try store.exportLoginData()
            expect(json.contains("\"format\" : \"coda-login\"") || json.contains("\"format\":\"coda-login\""),
                   "exportLoginData coda format")
            expect(json.contains("\"version\""), "exportLoginData version")
            let fresh = AccountStore()
            let n = try fresh.importLoginData(json)
            expect(n == 2, "importLoginData count", "got \(n)")
            expect(fresh.isLoggedIn("qq"), "imported qq usable")
            fresh.remove("qq:987654")
            expect(!fresh.isLoggedIn("qq"), "remove qq")
            do {
                _ = try fresh.importLoginData("{\"format\":\"other\",\"version\":1,\"accounts\":[]}")
                expect(false, "import invalid format rejected")
            } catch { expect(true, "import invalid format rejected") }
        } catch {
            expect(false, "export/import roundtrip", "\(error)")
        }
    }
}
