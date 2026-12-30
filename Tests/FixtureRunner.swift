import Foundation

/// 离线夹具测试：不依赖外网，验证 QQ 搜索与 vkey 的解析逻辑。
@main
struct FixtureRunner {
    static func main() {
        var failed = 0
        func check(_ ok: Bool, _ name: String, _ detail: String = "") {
            print("  \(ok ? "PASS" : "FAIL") \(name) \(detail)")
            if !ok { failed += 1 }
        }

        if let data = FileManager.default.contents(atPath: "Tests/Fixtures/qq_search.json") {
            let list = MusicSources.parseQQSearch(data)
            check(list.count == 5, "qq_search count", "got \(list.count)")
            check(list.first?.name == "发如雪", "qq_search first name", list.first?.name ?? "")
            check(list.first?.mid == "0027oMO61wWi55", "qq_search songmid", list.first?.mid ?? "")
            check(list.first?.coverURL.contains("T002R300x300M000") == true, "qq_search cover")
        } else {
            check(false, "qq_search fixture missing")
        }

        if let data = FileManager.default.contents(atPath: "Tests/Fixtures/qq_vkey.json") {
            let info = MusicSources.parseQQPlay(data, format: "mp3", bitrate: 128000, quality: "320k")
            check(info != nil, "qq_vkey parse")
            check(info?.url.hasPrefix("https://isure.stream.qqmusic.qq.com/") == true, "qq_vkey url", String(info?.url.prefix(50) ?? ""))
            check(info?.headers["Referer"] == "https://y.qq.com/", "qq_vkey headers")
        } else {
            check(false, "qq_vkey fixture missing")
        }

        print(failed == 0 ? "FIXTURE RESULT: ALL PASS" : "FIXTURE RESULT: \(failed) FAILURES")
        if failed > 0 { exit(1) }
    }
}
