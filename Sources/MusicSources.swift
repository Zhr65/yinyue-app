import Foundation

/// 内置音源：全部由用户设备直连，不经过任何自建服务器。
/// 包含：网易云 weapi/eapi、QQ musicu/vkey、酷我、GDStudio 聚合（星海）、汽水 H5。
enum MusicSources {

    static let ua = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
    static let gdBase = "https://music-api.gdstudio.xyz/api.php?use_xbridge3=true&loader_name=forest&need_sec_link=1&sec_link_scene=im&theme=light"

    // MARK: - 聚合搜索

    /// 并行请求网易云 / QQ / 酷我三大实测主源，按轮询合并去重。
    static func search(_ keyword: String, limit: Int = 30,
                       cookies: [String: [String: String]] = [:]) async -> [Track] {
        let kw = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !kw.isEmpty else { return [] }

        async let wy = neteaseSearch(kw, limit: limit, cookie: cookies["wy"] ?? [:])
        async let qq = qqSearch(kw, limit: limit, cookie: cookies["qq"] ?? [:])
        async let kwResult = kuwoSearch(kw, limit: limit)

        let lists = await [wy, qq, kwResult]
        var out = [Track]()
        var seen = Set<String>()
        var idx = 0
        while out.count < limit {
            var added = false
            for list in lists {
                if idx < list.count {
                    let t = list[idx]
                    let fingerprint = dedupeKey(t)
                    if !seen.contains(fingerprint) {
                        seen.insert(fingerprint)
                        out.append(t)
                    }
                    added = true
                    if out.count >= limit { break }
                }
            }
            if !added { break }
            idx += 1
        }
        return out
    }

    /// 跨平台去重键：规范化歌名 + 首位歌手，保留先出现的源（wy > qq > kw）。
    private static func dedupeKey(_ t: Track) -> String {
        func norm(_ s: String) -> String {
            s.lowercased()
                .replacingOccurrences(of: #"[\s\-_,，。.!！?？·'\"“”‘’()（）]"#, with: "", options: .regularExpression)
        }
        let primary = t.artists.components(separatedBy: CharacterSet(charactersIn: "/&、,，")).first ?? t.artists
        return norm(t.name) + "|" + norm(primary)
    }

    /// 播放地址：原平台直连优先；失败按「歌名 + 歌手」跨平台自愈，
    /// 顺序为酷我（VIP 兜底实测可用）→ QQ → 网易云 → GDStudio → 汽水。
    static func play(_ track: Track, quality: String = "320k",
                     cookies: [String: [String: String]] = [:]) async throws -> PlayInfo {
        var errors: [String] = []
        switch track.source {
        case "wy":
            if let p = try? await neteasePlay(track, quality: quality, cookie: cookies["wy"] ?? [:]) { return p }
            errors.append("网易云")
        case "qq":
            if let p = try? await qqPlay(track, quality: quality, cookie: cookies["qq"] ?? [:]) { return p }
            errors.append("QQ")
        case "kw":
            if let p = try? await kuwoPlay(track) { return p }
            errors.append("酷我")
        default: break
        }
        let query = matchQuery(track)
        // 自愈 1：酷我跨平台兜底（VIP 歌实测可用）
        if track.source != "kw" {
            for alt in await kuwoSearch(query, limit: 6).prefix(3) {
                let t = Track(id: alt.id, source: "kw", name: alt.name, artists: alt.artists,
                              album: alt.album, coverURL: alt.coverURL, duration: alt.duration, quality: quality)
                if let p = try? await kuwoPlay(t) {
                    return PlayInfo(url: p.url, format: p.format, bitrate: p.bitrate,
                                    quality: p.quality, headers: p.headers,
                                    sourceUsed: "酷我 · 自愈切源")
                }
            }
            errors.append("酷我自愈")
        }
        // 自愈 2：QQ / 网易云同曲
        if track.source != "qq" {
            for alt in await qqSearch(query, limit: 6, cookie: cookies["qq"] ?? [:]).prefix(3) {
                let t = Track(id: alt.id, source: "qq", name: alt.name, artists: alt.artists,
                              album: alt.album, coverURL: alt.coverURL, duration: alt.duration,
                              quality: quality, mid: alt.mid)
                if let p = try? await qqPlay(t, quality: quality, cookie: cookies["qq"] ?? [:]) {
                    return PlayInfo(url: p.url, format: p.format, bitrate: p.bitrate,
                                    quality: p.quality, headers: p.headers,
                                    sourceUsed: "QQ 音乐 · 自愈切源")
                }
            }
            errors.append("QQ 自愈")
        }
        if track.source != "wy" {
            for alt in await neteaseSearch(query, limit: 6, cookie: cookies["wy"] ?? [:]).prefix(3) {
                let t = Track(id: alt.id, source: "wy", name: alt.name, artists: alt.artists,
                              album: alt.album, coverURL: alt.coverURL, duration: alt.duration, quality: quality)
                if let p = try? await neteasePlay(t, quality: quality, cookie: cookies["wy"] ?? [:]) {
                    return PlayInfo(url: p.url, format: p.format, bitrate: p.bitrate,
                                    quality: p.quality, headers: p.headers,
                                    sourceUsed: "网易云 · 自愈切源")
                }
            }
            errors.append("网易云自愈")
        }
        // 末级兜底
        if let p = try? await gdPlay(track, quality: quality) { return p }
        if let p = try? await qishuiPlay(track) { return p }
        throw SourceError.unavailable(errors.isEmpty ? "所有音源" : errors.joined(separator: " / "))
    }

    static func lyrics(_ track: Track, cookie: [String: String] = [:]) async -> String? {
        switch track.source {
        case "wy":
            if let l = try? await neteaseLyrics(track, cookie: cookie) { return l }
        case "qq":
            if let l = try? await qqLyrics(track) { return l }
        case "kw":
            if let l = await kuwoLyrics(track) { return l }
        default: break
        }
        if let l = await gdLyrics(track), !l.isEmpty { return l }
        return nil
    }

    /// 跨源匹配用的查询串。去掉常见括号后缀，避免搜不到。
    private static func matchQuery(_ track: Track) -> String {
        let cleaned = track.name
            .replacingOccurrences(of: #"[（(].*?[）)]"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return track.artists.isEmpty ? cleaned : "\(cleaned) \(track.artists)"
    }

    // MARK: - HTTP 基础

    /// GET 带重试：对 429 / 5xx 退避重试，避免聚合源限流直接失败。
    private static func fetchData(_ url: URL, headers: [String: String] = [:]) async throws -> Data {
        var lastError: Error = SourceError.unavailable("网络繁忙")
        for attempt in 0..<4 {
            var req = URLRequest(url: url)
            req.httpMethod = "GET"
            req.setValue(ua, forHTTPHeaderField: "User-Agent")
            headers.forEach { req.setValue($0.value, forHTTPHeaderField: $0.key) }
            do {
                let (data, resp) = try await URLSession.shared.data(for: req)
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                if code == 429 || code >= 500 {
                    lastError = SourceError.unavailable("HTTP \(code)")
                    try await Task.sleep(nanoseconds: UInt64(800_000_000 * (attempt + 1)))
                    continue
                }
                guard code == 200, !data.isEmpty else {
                    lastError = SourceError.unavailable("HTTP \(code)")
                    try await Task.sleep(nanoseconds: 400_000_000)
                    continue
                }
                return data
            } catch {
                lastError = error
                try? await Task.sleep(nanoseconds: 400_000_000)
            }
        }
        throw lastError
    }

    private static func getJSON(_ url: URL, headers: [String: String] = [:]) async throws -> [String: Any] {
        let data = try await fetchData(url, headers: headers)
        return (try JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    private static func postForm(_ url: URL, form: [String: String], headers: [String: String] = [:]) async throws -> [String: Any] {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        req.setValue(ua, forHTTPHeaderField: "User-Agent")
        headers.forEach { req.setValue($0.value, forHTTPHeaderField: $0.key) }
        // 严格 form-urlencoded：base64 的 + / = 必须转义，否则服务端解出脏数据。
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        let body = form.map { key, val in
            let k = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
            let v = val.addingPercentEncoding(withAllowedCharacters: allowed) ?? val
            return "\(k)=\(v)"
        }.joined(separator: "&")
        req.httpBody = Data(body.utf8)
        let (data, _) = try await URLSession.shared.data(for: req)
        return (try JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    private static func cookieHeader(_ dict: [String: String]) -> String {
        dict.map { "\($0.key)=\($0.value)" }.joined(separator: "; ")
    }

    // MARK: - 网易云（weapi / eapi）

    static func neteaseSearch(_ keyword: String, limit: Int, cookie: [String: String]) async -> [Track] {
        guard let url = URL(string: "https://music.163.com/weapi/search/get") else { return [] }
        let enc = NeteaseCrypto.weapi(["s": keyword, "type": 1, "limit": limit, "offset": 0, "total": true])
        var h = ["Referer": "https://music.163.com/"]
        if !cookie.isEmpty { h["Cookie"] = cookieHeader(cookie) }
        guard let json = try? await postForm(url, form: enc, headers: h),
              let result = json["result"] as? [String: Any],
              let list = result["songs"] as? [[String: Any]] else { return [] }
        var tracks = list.compactMap { s -> Track? in
            guard let id = s["id"] else { return nil }
            let al = (s["al"] as? [String: Any]) ?? (s["album"] as? [String: Any])
            let ar = ((s["ar"] as? [[String: Any]]) ?? (s["artists"] as? [[String: Any]]))?
                .compactMap { $0["name"] as? String }.joined(separator: " / ") ?? ""
            let duration = (s["dt"] as? NSNumber)?.doubleValue ?? (s["duration"] as? NSNumber)?.doubleValue ?? 0
            return Track(id: "\(id)", source: "wy", name: (s["name"] as? String) ?? "",
                         artists: ar, album: (al?["name"] as? String) ?? "",
                         coverURL: (al?["picUrl"] as? String) ?? "",
                         duration: duration / 1000,
                         fee: (s["fee"] as? NSNumber)?.intValue ?? 0)
        }
        // weapi 搜索结果的 album 只有 picId，没有 picUrl；用 song/detail 补封面。
        let ids = tracks.map { $0.id }
        let covers = await neteaseCovers(ids)
        for i in tracks.indices where tracks[i].coverURL.isEmpty {
            tracks[i].coverURL = covers[tracks[i].id] ?? ""
        }
        return tracks
    }

    private static func neteaseCovers(_ ids: [String]) async -> [String: String] {
        guard !ids.isEmpty else { return [:] }
        var comps = URLComponents(string: "https://music.163.com/api/song/detail")!
        comps.queryItems = [URLQueryItem(name: "ids", value: "[" + ids.joined(separator: ",") + "]")]
        guard let url = comps.url,
              let data = try? await fetchData(url, headers: ["Referer": "https://music.163.com/"]),
              let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let songs = json["songs"] as? [[String: Any]] else { return [:] }
        var out = [String: String]()
        for s in songs {
            guard let id = (s["id"] as? NSNumber)?.stringValue,
                  let al = s["album"] as? [String: Any],
                  let pic = al["picUrl"] as? String, !pic.isEmpty else { continue }
            out[id] = pic
        }
        return out
    }

    static func neteasePlay(_ track: Track, quality: String, cookie: [String: String]) async throws -> PlayInfo? {
        guard let id = Int(track.id), let url = URL(string: "https://music.163.com/weapi/song/enhance/player/url") else { return nil }
        let brs = quality == "flac" || quality == "flac24bit" ? [999000, 320000, 128000] : [320000, 128000]
        var h = ["Referer": "https://music.163.com/"]
        if !cookie.isEmpty { h["Cookie"] = cookieHeader(cookie) }
        for br in brs {
            let enc = NeteaseCrypto.weapi(["ids": "[\(id)]", "br": br])
            guard let json = try? await postForm(url, form: enc, headers: h),
                  let rows = json["data"] as? [[String: Any]], let row = rows.first,
                  let u = row["url"] as? String, !u.isEmpty else { continue }
            // 网易云 CDN 常返回 http://，真机 ATS 会拦截；126.net 支持 https，统一升级。
            let secure = u.hasPrefix("http://") ? "https://" + u.dropFirst(7) : u
            return PlayInfo(url: secure, format: (row["type"] as? String) ?? "mp3",
                            bitrate: (row["br"] as? NSNumber)?.intValue ?? br,
                            quality: quality, sourceUsed: "网易云")
        }
        return nil
    }

    static func neteaseLyrics(_ track: Track, cookie: [String: String]) async throws -> String? {
        guard let id = Int(track.id), let url = URL(string: "https://music.163.com/weapi/song/lyric") else { return nil }
        var h = ["Referer": "https://music.163.com/"]
        if !cookie.isEmpty { h["Cookie"] = cookieHeader(cookie) }
        let enc = NeteaseCrypto.weapi(["id": id, "lv": -1, "kv": -1, "tv": -1])
        let json = try await postForm(url, form: enc, headers: h)
        return ((json["lrc"] as? [String: Any])?["lyric"] as? String)
    }

    /// 网易云扫码登录 eapi
    static func neteaseQRKey() async throws -> String {
        guard let url = URL(string: "https://music.163.com/eapi/login/qrcode/unikey") else { throw SourceError.unavailable("网易云") }
        let params = NeteaseCrypto.eapi("/api/login/qrcode/unikey", ["type": 3])
        let json = try await postForm(url, form: ["params": params], headers: ["Referer": "https://music.163.com/"])
        return (json["unikey"] as? String) ?? ""
    }

    static func neteaseQRCheck(_ key: String) async throws -> (code: Int, cookie: String, nickname: String) {
        guard let url = URL(string: "https://music.163.com/eapi/login/qrcode/client/login") else { throw SourceError.unavailable("网易云") }
        let params = NeteaseCrypto.eapi("/api/login/qrcode/client/login", ["key": key, "type": 3])
        let json = try await postForm(url, form: ["params": params], headers: ["Referer": "https://music.163.com/"])
        return ((json["code"] as? NSNumber)?.intValue ?? -1,
                (json["cookie"] as? String) ?? "",
                (json["nickname"] as? String) ?? "")
    }

    // MARK: - QQ 音乐

    static func qqSearch(_ keyword: String, limit: Int, cookie: [String: String]) async -> [Track] {
        var comps = URLComponents(string: "https://c.y.qq.com/soso/fcgi-bin/search_for_qq_cp")!
        comps.queryItems = [
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "inCharset", value: "utf8"),
            URLQueryItem(name: "outCharset", value: "utf-8"),
            URLQueryItem(name: "notice", value: "0"),
            URLQueryItem(name: "platform", value: "yqq.json"),
            URLQueryItem(name: "w", value: keyword),
            URLQueryItem(name: "p", value: "1"),
            URLQueryItem(name: "n", value: "\(limit)"),
            URLQueryItem(name: "t", value: "0"),
            URLQueryItem(name: "remoteplace", value: "txt.yqq.song"),
        ]
        guard let data = try? await fetchData(comps.url!, headers: ["Referer": "https://y.qq.com/"]) else { return [] }
        return parseQQSearch(data)
    }

    /// 解析 search_for_qq_cp JSON（独立函数便于离线夹具测试）。
    static func parseQQSearch(_ data: Data) -> [Track] {
        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let list = (((json["data"] as? [String: Any])?["song"] as? [String: Any])?["list"] as? [[String: Any]]) else { return [] }
        return list.compactMap { s in
            guard let mid = s["songmid"] as? String, !mid.isEmpty else { return nil }
            let singers = (s["singer"] as? [[String: Any]])?.compactMap { $0["name"] as? String }.joined(separator: " / ") ?? ""
            let albumMid = (s["albummid"] as? String) ?? ""
            return Track(id: mid, source: "qq", name: (s["songname"] as? String) ?? "",
                         artists: singers, album: (s["albumname"] as? String) ?? "",
                         coverURL: albumMid.isEmpty ? "" : "https://y.qq.com/music/photo_new/T002R300x300M000\(albumMid).jpg",
                         duration: ((s["interval"] as? NSNumber)?.doubleValue ?? 0),
                         fee: (s["fee"] as? NSNumber)?.intValue ?? 0, mid: mid)
        }
    }

    static func qqPlay(_ track: Track, quality: String, cookie: [String: String]) async throws -> PlayInfo? {
        let mid = track.mid.isEmpty ? track.id : track.mid
        let brs = quality == "flac" ? ["F000", "M800", "M500", "C400", "RS02"] : ["M800", "M500", "C400", "RS02"]
        let uin = cookie["uin"] ?? "0"
        let key = cookie["qm_keyst"] ?? cookie["musickey"] ?? ""
        for br in brs {
            let ext = br.hasPrefix("F") ? "flac" : (br.hasPrefix("C") ? "m4a" : "mp3")
            let fn = "\(br)\(mid).\(ext)"
            let param: [String: Any] = [
                "filename": [fn], "guid": "10000", "songmid": [mid], "songtype": [0],
                "uin": uin, "loginflag": key.isEmpty ? 0 : 1, "platform": "20",
            ]
            let payload: [String: Any] = [
                "comm": ["uin": Int(uin) ?? 0, "format": "json", "ct": key.isEmpty ? 24 : 19, "cv": 0, "g_tk": 5381],
                "req": ["module": "CDN.SrfCdnDispatchServer", "method": "GetCdnDispatch", "param": ["guid": "10000", "calltype": 0, "userip": ""]],
                "req_0": ["module": "vkey.GetVkeyServer", "method": "CgiGetVkey", "param": param],
            ]
            guard let data = try? JSONSerialization.data(withJSONObject: payload),
                  let ds = String(data: data, encoding: .utf8),
                  var comps = URLComponents(string: "https://u.y.qq.com/cgi-bin/musicu.fcg") else { continue }
            comps.queryItems = [URLQueryItem(name: "format", value: "json"), URLQueryItem(name: "data", value: ds)]
            var h = ["Referer": "https://y.qq.com/", "Origin": "https://y.qq.com"]
            if !cookie.isEmpty { h["Cookie"] = cookieHeader(cookie) }
            guard let data = try? await fetchData(comps.url!, headers: h) else { continue }
            let bitrate = br.hasPrefix("F") ? 999000 : (br.hasPrefix("M8") ? 320000 : 128000)
            if let p = parseQQPlay(data, format: ext, bitrate: bitrate, quality: quality) { return p }
        }
        return nil
    }

    /// 解析 musicu vkey JSON（独立函数便于离线夹具测试）。
    static func parseQQPlay(_ data: Data, format: String, bitrate: Int, quality: String) -> PlayInfo? {
        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let req0 = json["req_0"] as? [String: Any],
              let d = req0["data"] as? [String: Any],
              let infos = d["midurlinfo"] as? [[String: Any]], let info = infos.first,
              let purl = info["purl"] as? String, !purl.isEmpty else { return nil }
        let url = purl.hasPrefix("http") ? purl : "https://isure.stream.qqmusic.qq.com/\(purl)"
        return PlayInfo(url: url, format: format, bitrate: bitrate,
                        quality: quality, headers: ["Referer": "https://y.qq.com/"], sourceUsed: "QQ 音乐")
    }

    static func qqLyrics(_ track: Track) async throws -> String? {
        let mid = track.mid.isEmpty ? track.id : track.mid
        var comps = URLComponents(string: "https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg")!
        comps.queryItems = [URLQueryItem(name: "songmid", value: mid), URLQueryItem(name: "format", value: "json"),
                            URLQueryItem(name: "nobase64", value: "1"), URLQueryItem(name: "g_tk", value: "5381")]
        guard let json = try? await getJSON(comps.url!, headers: ["Referer": "https://y.qq.com/"]) else { return nil }
        return json["lyric"] as? String
    }

    // MARK: - 酷我

    static func kuwoSearch(_ keyword: String, limit: Int) async -> [Track] {
        var comps = URLComponents(string: "https://search.kuwo.cn/r.s")!
        comps.queryItems = [URLQueryItem(name: "all", value: keyword), URLQueryItem(name: "ft", value: "music"),
                            URLQueryItem(name: "rformat", value: "json"), URLQueryItem(name: "encoding", value: "utf8"),
                            URLQueryItem(name: "pn", value: "0"), URLQueryItem(name: "rn", value: "\(limit)")]
        guard let (data, _) = try? await URLSession.shared.data(for: {
            var r = URLRequest(url: comps.url!); r.setValue(ua, forHTTPHeaderField: "User-Agent")
            r.setValue("http://www.kuwo.cn/", forHTTPHeaderField: "Referer"); return r
        }()),
        let text = String(data: data, encoding: .utf8) else { return [] }
        var out = [Track]()
        for part in text.split(separator: "{'AARTIST'").dropFirst() {
            let block = "{'AARTIST'\(part)"
            func field(_ name: String) -> String {
                let pattern = "'\(name)':'((?:\\\\.|[^'])*)'"
                guard let m = try? NSRegularExpression(pattern: pattern).firstMatch(in: block, range: NSRange(block.startIndex..., in: block)),
                      let r = Range(m.range(at: 1), in: block) else { return "" }
                return decodeKuwo(String(block[r]))
            }
            let rid = field("MUSICRID").replacingOccurrences(of: "MUSIC_", with: "")
            guard !rid.isEmpty else { continue }
            let pic = field("web_albumpic_short")
            out.append(Track(id: rid, source: "kw", name: field("SONGNAME").isEmpty ? field("NAME") : field("SONGNAME"),
                             artists: field("ARTIST").replacingOccurrences(of: "&", with: " / "),
                             album: field("ALBUM"),
                             coverURL: pic.isEmpty ? "" : "https://img4.kuwo.cn/star/albumcover/\(pic)",
                             duration: Double(field("DURATION")) ?? 0))
        }
        return out
    }

    /// 酷我返回的是双重转义的 JS 字符串（如 \\\\u0026），还原为正常文本。
    private static func decodeKuwo(_ raw: String) -> String {
        var s = raw
        for _ in 0..<2 {
            s = s.replacingOccurrences(of: "\\\\\\\\u0026", with: "&")
            s = s.replacingOccurrences(of: "\\\\u0026", with: "&")
            s = s.replacingOccurrences(of: "\\u0026", with: "&")
            s = s.replacingOccurrences(of: "\\\\/", with: "/")
            s = s.replacingOccurrences(of: "\\/", with: "/")
        }
        s = s.replacingOccurrences(of: "\\", with: "")
        s = s.replacingOccurrences(of: "&nbsp;", with: " ")
        s = s.replacingOccurrences(of: "&amp;", with: "&")
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func kuwoPlay(_ track: Track) async throws -> PlayInfo? {
        var comps = URLComponents(string: "https://antiserver.kuwo.cn/anti.s")!
        comps.queryItems = [URLQueryItem(name: "type", value: "convert_url3"),
                            URLQueryItem(name: "rid", value: "MUSIC_\(track.id)"),
                            URLQueryItem(name: "format", value: "mp3"),
                            URLQueryItem(name: "response", value: "url")]
        guard let json = try? await getJSON(comps.url!, headers: ["Referer": "https://www.kuwo.cn/"]),
              let u = json["url"] as? String, !u.isEmpty else { return nil }
        return PlayInfo(url: u, format: "mp3", bitrate: 128000, quality: "128k",
                        headers: ["Referer": "https://www.kuwo.cn/"], sourceUsed: "酷我")
    }

    static func kuwoLyrics(_ track: Track) async -> String? {
        var comps = URLComponents(string: "https://m.kuwo.cn/newh5/singles/songinfoandlrc")!
        comps.queryItems = [URLQueryItem(name: "musicId", value: track.id),
                            URLQueryItem(name: "httpsStatus", value: "1"),
                            URLQueryItem(name: "reqId", value: "req\(Int(Date().timeIntervalSince1970))")]
        guard let json = try? await getJSON(comps.url!, headers: ["Referer": "https://www.kuwo.cn/"]),
              let list = ((json["data"] as? [String: Any])?["lrclist"] as? [[String: Any]]) else { return nil }
        return list.compactMap { row in
            guard let t = Double("\(row["time"] ?? "0")") else { return nil }
            let m = Int(t) / 60, s = t - Double(m * 60)
            return String(format: "[%02d:%05.2f]%@", m, s, (row["lineLyric"] as? String) ?? "")
        }.joined(separator: "\n")
    }

    // MARK: - GDStudio 聚合（星海 / 非常刀 lx 源背后的可用端点）

    static func gdSearch(_ keyword: String, limit: Int) async -> [Track] {
        guard let base = URL(string: gdBase) else { return [] }
        var comps = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        comps.queryItems = (comps.queryItems ?? []) + [
            URLQueryItem(name: "types", value: "search"),
            URLQueryItem(name: "source", value: "netease"),
            URLQueryItem(name: "name", value: keyword),
            URLQueryItem(name: "count", value: "\(limit)"),
        ]
        guard let url = comps.url else { return [] }
        guard let data = try? await fetchData(url),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.compactMap { s in
            guard let id = s["id"] else { return nil }
            return Track(id: "\(id)", source: "gd",
                         name: (s["name"] as? String) ?? "",
                         artists: (s["artist"] as? [String])?.joined(separator: " / ") ?? "",
                         album: (s["album"] as? String) ?? "",
                         coverURL: ((s["pic_id"] as? String).map { "https://p1.music.126.net/\($0)/0.jpg" }) ?? "")
        }
    }

    static func gdPlay(_ track: Track, quality: String) async throws -> PlayInfo? {
        let source: String
        switch track.source {
        case "qq": source = "qq"
        case "kw": source = "kuwo"
        case "qs": source = "qishui"
        default: source = "netease"
        }
        let br = quality == "flac" || quality == "flac24bit" ? "999" : "320"
        guard let base = URL(string: gdBase) else { return nil }
        var comps = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        comps.queryItems = (comps.queryItems ?? []) + [
            URLQueryItem(name: "types", value: "url"),
            URLQueryItem(name: "source", value: source),
            URLQueryItem(name: "id", value: track.id),
            URLQueryItem(name: "br", value: br),
        ]
        guard let json = try? await getJSON(comps.url!), let u = json["url"] as? String, !u.isEmpty else { return nil }
        return PlayInfo(url: u, format: (json["br"] as? NSNumber)?.intValue == 999 ? "flac" : "mp3",
                        bitrate: (json["br"] as? NSNumber)?.intValue ?? 320000,
                        quality: quality, sourceUsed: "GDStudio 聚合")
    }

    static func gdLyrics(_ track: Track) async -> String? {
        guard let base = URL(string: gdBase) else { return nil }
        var comps = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        let src: String
        switch track.source {
        case "qq": src = "qq"
        case "kw": src = "kuwo"
        case "qs": src = "qishui"
        case "gd": src = "netease"
        default: src = "netease"
        }
        comps.queryItems = (comps.queryItems ?? []) + [
            URLQueryItem(name: "types", value: "lyric"),
            URLQueryItem(name: "source", value: src),
            URLQueryItem(name: "id", value: track.id),
        ]
        return (try? await getJSON(comps.url!))?["lyric"] as? String
    }

    // MARK: - 汽水音乐 H5（feichangdao 源）

    static func qishuiPlay(_ track: Track) async throws -> PlayInfo? {
        guard let url = URL(string: "https://api.qishui.com/luna/h5/track?track_id=\(track.id)") else { return nil }
        guard let json = try? await getJSON(url, headers: ["Referer": "https://qishui.douyin.com/"]),
              let songStr = (json["track_player"] as? [String: Any])?["video_model"] as? String,
              let songJSON = try? JSONSerialization.jsonObject(with: Data(songStr.utf8)) as? [String: Any],
              let first = (songJSON["video_list"] as? [[String: Any]])?.first,
              let u = first["main_url"] as? String, !u.isEmpty else { return nil }
        return PlayInfo(url: u, format: "mp3", bitrate: 320000, quality: "320k", sourceUsed: "汽水 H5")
    }
}
