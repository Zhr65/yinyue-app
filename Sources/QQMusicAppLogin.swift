import Foundation

/// QQ 音乐 App 扫码登录（MQTT over WebSocket）。
/// 协议流程：CreateQRCode → wss://mu.y.qq.com/ws/handshake → subscribe
///          → 收到 cookies 事件 → LoginServer.Login 换 musickey。
enum QQMusicAppLogin {
    struct QR {
        let id: String
        let image: Data
        let expiresAt: Date
        var isExpired: Bool { Date() >= expiresAt }
    }

    enum LoginError: LocalizedError {
        case message(String)
        var errorDescription: String? {
            switch self { case .message(let s): return s }
        }
    }

    private static let ua = "QQMusic 14090008(android 10)"

    static func createQR() async throws -> QR {
        let payload: [String: Any] = [
            "comm": ["ct": 23, "cv": 0, "v": 14090008, "tmeAppID": "qqmusic"],
            "req_0": [
                "module": "music.login.LoginServer",
                "method": "CreateQRCode",
                "param": ["tmeAppID": "qqmusic", "ct": 11, "cv": 14090008],
            ],
        ]
        let data = try await rpc(payload, method: "CreateQRCode")
        guard let id = data["qrcodeID"] as? String, !id.isEmpty,
              let encoded = (data["qrcode"] as? String)?.split(separator: ",").last,
              let image = Data(base64Encoded: String(encoded)),
              image.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]) else {
            throw LoginError.message("获取 QQ 音乐二维码失败，请刷新重试")
        }
        let ttl = max(10, min((data["expiresIn"] as? NSNumber)?.intValue ?? 180, 180))
        return QR(id: id, image: image, expiresAt: Date().addingTimeInterval(TimeInterval(ttl)))
    }

    /// 连接 MQTT 主题等待扫码结果；断线由调用方重新进入本函数即可复用同一个二维码。
    static func wait(_ qr: QR, onSubscribed: @escaping () -> Void,
                     onScanned: @escaping () -> Void) async throws -> (cookies: [String: String], nickname: String) {
        let ttl = qr.expiresAt.timeIntervalSinceNow
        guard ttl > 0 else { throw LoginError.message("二维码已过期，请刷新") }
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        var path = "/ws/handshake"
        for redirect in 0...3 {
            let socket = session.webSocketTask(with: URL(string: "wss://mu.y.qq.com" + path)!, protocols: ["mqtt"])
            socket.resume()
            let reader = SocketReader(socket: socket)
            let timeout = Task {
                try? await Task.sleep(nanoseconds: UInt64(max(1, ttl) * 1_000_000_000))
                socket.cancel(with: .goingAway, reason: nil)
            }
            defer {
                timeout.cancel()
                socket.cancel(with: .normalClosure, reason: nil)
            }

            let handshake: SocketReader.Packet
            do {
                try await socket.send(.data(SocketReader.connect(qr.id)))
                handshake = try await reader.next()
            } catch {
                throw LoginError.message("QQ 音乐扫码连接失败：\(error.localizedDescription)")
            }
            guard handshake.header >> 4 == 2, handshake.body.count >= 3 else {
                throw LoginError.message("QQ 音乐扫码连接异常")
            }
            let reason = handshake.body[1]
            if reason != 0 {
                let properties = try? SocketReader.properties(handshake.body, offset: 2)
                guard [0x9c, 0x9d].contains(reason), redirect < 3,
                      let ref = properties?.fields["serverReference"],
                      ref.range(of: #"^[A-Za-z0-9._:-]+$"#, options: .regularExpression) != nil else {
                    throw LoginError.message("QQ 音乐扫码连接被拒绝（\(reason)）")
                }
                path = "/ws/handshake/" + ref
                continue
            }

            do {
                try await socket.send(.data(SocketReader.subscribe(qr.id)))
            } catch {
                throw LoginError.message("QQ 音乐扫码订阅失败，请重试")
            }
            let ping = Task {
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 30_000_000_000)
                    try? await socket.send(.data(Data([0xc0, 0])))
                }
            }
            defer { ping.cancel() }

            while true {
                let packet: SocketReader.Packet
                do {
                    packet = try await reader.next()
                } catch {
                    throw LoginError.message("QQ 音乐扫码连接已断开，请重试")
                }
                try Task.checkCancellation()
                switch packet.header >> 4 {
                case 9:
                    guard let code = packet.body.last, code < 0x80 else {
                        throw LoginError.message("QQ 音乐扫码订阅失败")
                    }
                    onSubscribed()
                case 3:
                    guard let event = try? SocketReader.event(packet) else { continue }
                    switch event.type {
                    case "scanned":
                        onScanned()
                    case "cookies":
                        guard let jar = event.payload["cookies"] as? [String: [String: Any]],
                              let musicID = string(jar["qqmusic_uin"]?["value"]),
                              let number = UInt64(musicID),
                              let token = string(jar["qqmusic_key"]?["value"]) else {
                            throw LoginError.message("QQ 音乐登录凭证解析失败")
                        }
                        let fallback = string(jar["tmeLoginType"]?["value"]) == "1" ? 1 : 6
                        let response = try await loginCall(
                            "Login",
                            params: ["musicid": NSNumber(value: number),
                                     "qrCodeID": qr.id, "token": token],
                            comm: ["tmeLoginType": 6])
                        return try credentials(response, defaultLoginType: fallback)
                    case "timeout":
                        throw LoginError.message("二维码已过期，请刷新")
                    case "canceled":
                        throw LoginError.message("已在 QQ 音乐 App 取消登录")
                    case "loginFailed":
                        throw LoginError.message("QQ 音乐 App 登录失败，请刷新二维码")
                    default:
                        break
                    }
                default:
                    break
                }
            }
        }
        throw LoginError.message("QQ 音乐扫码连接失败，请重试")
    }

    // MARK: - musicu RPC

    private static func loginCall(_ method: String, params: [String: Any],
                                  comm: [String: Any] = [:]) async throws -> [String: Any] {
        var baseComm: [String: Any] = ["ct": 23, "cv": 0, "v": 14090008, "tmeAppID": "qqmusic"]
        comm.forEach { baseComm[$0.key] = $0.value }
        return try await rpc(["comm": baseComm,
                              "req_0": ["module": "music.login.LoginServer", "method": method, "param": params]],
                             method: method)
    }

    private static func rpc(_ payload: [String: Any], method: String) async throws -> [String: Any] {
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else {
            throw LoginError.message("请求参数错误")
        }
        var req = URLRequest(url: URL(string: "https://u.y.qq.com/cgi-bin/musicu.fcg")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(ua, forHTTPHeaderField: "User-Agent")
        req.httpBody = body
        let (data, _) = try await URLSession.shared.data(for: req)
        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let req0 = json["req_0"] as? [String: Any] else {
            throw LoginError.message("QQ 音乐 \(method) 请求失败")
        }
        if let code = (json["code"] as? NSNumber)?.intValue, code != 0 {
            throw LoginError.message("QQ 音乐 \(method) 失败（\(code)）")
        }
        if let code = (req0["code"] as? NSNumber)?.intValue, code != 0 {
            throw LoginError.message("QQ 音乐 \(method) 失败（\(code)）")
        }
        return (req0["data"] as? [String: Any]) ?? [:]
    }

    private static func credentials(_ data: [String: Any], defaultLoginType: Int) throws
        -> (cookies: [String: String], nickname: String) {
        let id = [data["str_musicid"], data["musicid"]].compactMap(string).first { $0 != "0" }
        guard let id, let key = string(data["musickey"]) else {
            throw LoginError.message("QQ 音乐凭证换取失败，请刷新二维码")
        }
        let loginType = (data["loginType"] as? NSNumber)?.intValue ?? defaultLoginType
        var result = ["uin": id, "str_musicid": id,
                      "qqmusic_key": key, "qm_keyst": key, "musickey": key,
                      "music_login_type": String(loginType)]
        if loginType == 1 { result["wxuin"] = "o" + id }
        for key in ["encryptUin", "openid", "unionid", "refresh_token", "refresh_key",
                    "musickeyCreateTime", "keyExpiresIn", "logo", "nick"] {
            if let value = string(data[key]) { result[key] = value }
        }
        if loginType == 1 { result["wxopenid"] = result["openid"] ?? "" }
        return (result, result["nick"] ?? "QQ 音乐用户")
    }

    private static func string(_ value: Any?) -> String? {
        let s = (value as? String) ?? (value as? NSNumber)?.stringValue ?? ""
        return s.isEmpty ? nil : s
    }
}

/// 最小 MQTT 3.1.1 报文读写器（仅用于 QQ 音乐 App 扫码主题）。
private final class SocketReader {
    typealias Packet = (header: UInt8, body: [UInt8])
    private let socket: URLSessionWebSocketTask
    private var bytes: [UInt8] = []

    init(socket: URLSessionWebSocketTask) { self.socket = socket }

    func next() async throws -> Packet {
        while true {
            if !bytes.isEmpty, let length = Self.variable(bytes, at: 1),
               bytes.count >= length.next + length.value {
                let end = length.next + length.value
                let packet = (bytes[0], Array(bytes[length.next..<end]))
                bytes.removeFirst(end)
                return packet
            }
            guard bytes.count < 1_048_576 else { throw QQMusicAppLogin.LoginError.message("MQTT 报文异常") }
            let message = try await socket.receive()
            guard case .data(let data) = message else { continue }
            bytes.append(contentsOf: data)
        }
    }

    static func connect(_ id: String) -> Data {
        let values = [("tmeAppID", "qqmusic"), ("business", "management"), ("hashTag", id),
                      ("clientTag", "management.user"), ("userID", id)]
        let props = [UInt8(0x15)] + utf8("pass") + userProperties(values)
        let clientID = "\(Int(Date().timeIntervalSince1970 * 1000))\(Int.random(in: 1000...9999))"
        return packet(0x10, utf8("MQTT") + [5, 2, 0, 45] + length(props.count) + props + utf8(clientID))
    }

    static func subscribe(_ id: String) -> Data {
        let props = userProperties([("authorization", "tmelogin"), ("pubsub", "unicast")])
        return packet(0x82, [0, 1] + length(props.count) + props + utf8("management.qrcode_login/" + id) + [0])
    }

    static func event(_ packet: Packet) throws -> (type: String, payload: [String: Any]) {
        let topic = try readString(packet.body, at: 0)
        let offset = topic.next + ((packet.header & 6) == 0 ? 0 : 2)
        let props = try properties(packet.body, offset: offset)
        guard props.next <= packet.body.count else {
            throw QQMusicAppLogin.LoginError.message("MQTT 报文异常")
        }
        let data = Data(packet.body[props.next...])
        let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        return (props.fields["type"] ?? "", payload)
    }

    static func properties(_ bytes: [UInt8], offset: Int) throws -> (fields: [String: String], next: Int) {
        guard let size = variable(bytes, at: offset), size.next + size.value <= bytes.count else {
            throw QQMusicAppLogin.LoginError.message("MQTT 属性异常")
        }
        let end = size.next + size.value
        var cursor = size.next
        var result: [String: String] = [:]
        while cursor < end {
            let id = bytes[cursor]
            cursor += 1
            switch id {
            case 0x26:
                let key = try readString(bytes, at: cursor)
                let value = try readString(bytes, at: key.next)
                result[key.value] = value.value
                cursor = value.next
            case 0x03, 0x08, 0x12, 0x15, 0x1a, 0x1c, 0x1f, 0x09, 0x16:
                let value = try readString(bytes, at: cursor)
                if id == 0x1c { result["serverReference"] = value.value }
                cursor = value.next
            case 0x13, 0x21, 0x22, 0x23: cursor += 2
            case 0x02, 0x11, 0x18, 0x27: cursor += 4
            case 0x01, 0x17, 0x19, 0x24, 0x25, 0x28, 0x29, 0x2a: cursor += 1
            case 0x0b:
                guard let value = variable(bytes, at: cursor) else {
                    throw QQMusicAppLogin.LoginError.message("MQTT 属性异常")
                }
                cursor = value.next
            default:
                throw QQMusicAppLogin.LoginError.message("MQTT 属性异常")
            }
            guard cursor <= end else { throw QQMusicAppLogin.LoginError.message("MQTT 属性异常") }
        }
        return (result, end)
    }

    private static func readString(_ bytes: [UInt8], at offset: Int) throws -> (value: String, next: Int) {
        guard offset + 2 <= bytes.count else { throw QQMusicAppLogin.LoginError.message("MQTT 报文异常") }
        let start = offset + 2
        let end = start + Int(bytes[offset]) * 256 + Int(bytes[offset + 1])
        guard end <= bytes.count else { throw QQMusicAppLogin.LoginError.message("MQTT 报文异常") }
        return (String(decoding: bytes[start..<end], as: UTF8.self), end)
    }

    private static func variable(_ bytes: [UInt8], at offset: Int) -> (value: Int, next: Int)? {
        var result = 0
        for i in 0..<4 where offset + i < bytes.count {
            let byte = bytes[offset + i]
            result |= Int(byte & 127) << (7 * i)
            if byte & 128 == 0 { return (result, offset + i + 1) }
        }
        return nil
    }

    private static func length(_ count: Int) -> [UInt8] {
        var remaining = count
        var result: [UInt8] = []
        repeat {
            let byte = UInt8(remaining & 127)
            remaining >>= 7
            result.append(remaining > 0 ? byte | 128 : byte)
        } while remaining > 0
        return result
    }

    private static func utf8(_ string: String) -> [UInt8] {
        let bytes = Array(string.utf8)
        return [UInt8((bytes.count >> 8) & 255), UInt8(bytes.count & 255)] + bytes
    }

    private static func userProperties(_ values: [(String, String)]) -> [UInt8] {
        values.flatMap { [0x26] + utf8($0.0) + utf8($0.1) }
    }

    private static func packet(_ header: UInt8, _ body: [UInt8]) -> Data {
        Data([header] + length(body.count) + body)
    }
}
