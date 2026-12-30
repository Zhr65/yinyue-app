import Foundation

struct Track: Identifiable, Hashable, Codable {
    var id: String
    var source: String      // wy / qq / kw / qs / gd
    var name: String
    var artists: String
    var album: String = ""
    var coverURL: String = ""
    var duration: Double = 0
    var quality: String = ""
    var fee: Int = 0
    var mid: String = ""    // QQ songmid

    var key: String { "\(source):\(id)" }
    var subtitle: String {
        if album.isEmpty { return artists }
        if artists.isEmpty { return album }
        return "\(artists) · \(album)"
    }
}

struct PlayInfo {
    var url: String
    var format: String = "mp3"
    var bitrate: Int = 0
    var quality: String = "128k"
    var headers: [String: String] = [:]
    var sourceUsed: String = ""
}

struct Account: Identifiable, Codable {
    var provider: String
    var nickname: String
    var avatarURL: String = ""
    var cookies: [String: String] = [:]
    var enabled: Bool = true
    var id: String { provider }
}

/// 实验性功能（逆向自 TuneFreeNext 4.3.9 appearance_settings_page.dart）
struct ExperimentalFlags: Codable {
    var fluidBackground = false
    var dynamicArtwork = false
    var rhythmReactive = false
    var liquidGlassChrome = false
}

enum SourceError: LocalizedError {
    case noResult(String)
    case unavailable(String)
    case authRequired(String)

    var errorDescription: String? {
        switch self {
        case .noResult(let s): return "没有找到「\(s)」"
        case .unavailable(let s): return "\(s) 暂时不可用"
        case .authRequired(let s): return "\(s) 需要登录"
        }
    }
}
