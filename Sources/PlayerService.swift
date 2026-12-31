import Foundation
import AVFoundation
import SwiftUI
import Combine

@MainActor
final class PlayerService: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var current: Track?
    @Published var queue: [Track] = []
    @Published var queueIndex = -1
    @Published var playing = false
    @Published var loading = false
    @Published var errorMessage: String?
    @Published var sourceHint: String?
    @Published var lyrics: String = ""
    @Published var liked: Set<String> = []
    @Published var recent: [Track] = []
    @Published var experimental = ExperimentalFlags() {
        didSet { saveExperimental() }
    }
    @Published var beatLevel: Double = 0
    @Published var dominantColor: Color = .black
    @Published var qualityLabel: String = ""
    @Published var shuffleEnabled = false
    @Published var repeatOn = false
    @Published var position: Double = 0
    @Published var duration: Double = 0
    @Published var volume: Double = 1.0 {
        didSet { player?.volume = Float(max(0, min(1, volume))) }
    }

    private var player: AVAudioPlayer?
    private var timer: Timer?
    let accounts: AccountStore
    private let prefs = UserDefaults.standard

    init(accounts: AccountStore) {
        self.accounts = accounts
        super.init()
        self.liked = Set(prefs.stringArray(forKey: "liked") ?? [])
        if let data = prefs.data(forKey: "experimental"),
           let flags = try? JSONDecoder().decode(ExperimentalFlags.self, from: data) {
            self.experimental = flags
        }
        if let data = prefs.data(forKey: "recent"),
           let arr = try? JSONDecoder().decode([Track].self, from: data) {
            self.recent = arr
        }
    }

    func saveExperimental() {
        if let data = try? JSONEncoder().encode(experimental) {
            prefs.set(data, forKey: "experimental")
        }
    }

    func playTrack(_ track: Track, context: [Track]? = nil) {
        queue = context ?? [track]
        queueIndex = queue.firstIndex(where: { $0.key == track.key }) ?? 0
        Task { await loadAndPlay(track) }
    }

    func playAll(_ list: [Track]) {
        guard let first = list.first else { return }
        playTrack(first, context: list)
    }

    func retry() {
        guard let t = current else { return }
        errorMessage = nil
        Task { await loadAndPlay(t) }
    }

    func togglePlay() {
        if let p = player {
            if p.isPlaying { p.pause(); playing = false }
            else { try? AVAudioSession.sharedInstance().setActive(true); _ = p.play(); playing = true }
        } else if let t = current {
            Task { await loadAndPlay(t) }
        }
    }

    func next() {
        guard !queue.isEmpty else { return }
        let i = shuffleEnabled && queue.count > 1
            ? Int.random(in: 0..<queue.count) : (queueIndex + 1) % queue.count
        queueIndex = i
        Task { await loadAndPlay(queue[i]) }
    }

    func previous() {
        guard !queue.isEmpty else { return }
        let i = (queueIndex - 1 + queue.count) % queue.count
        queueIndex = i
        Task { await loadAndPlay(queue[i]) }
    }

    func toggleShuffle() { shuffleEnabled.toggle() }
    func cycleRepeat() { repeatOn.toggle() }

    func seek(_ fraction: Double) {
        guard let p = player else { return }
        p.currentTime = p.duration * fraction
        position = p.currentTime
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let p = self.player else { return }
                self.duration = p.duration
                self.position = p.currentTime
                if self.experimental.rhythmReactive && self.playing {
                    p.updateMeters()
                    let power = Double(p.averagePower(forChannel: 0))
                    let level = max(0, min(1, (power + 32) / 32))
                    self.beatLevel = self.beatLevel * 0.55 + level * 0.45
                } else if self.beatLevel != 0 {
                    self.beatLevel = 0
                }
            }
        }
    }

    func toggleLike(_ track: Track) {
        if liked.contains(track.key) { liked.remove(track.key) }
        else { liked.insert(track.key) }
        prefs.set(Array(liked), forKey: "liked")
    }

    private func loadAndPlay(_ track: Track) async {
        current = track
        loading = true
        errorMessage = nil
        sourceHint = "正在为你找更好的版本…"
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}
        // 记录最近播放
        recent.removeAll { $0.key == track.key }
        recent.insert(track, at: 0)
        if recent.count > 50 { recent = Array(recent.prefix(50)) }
        if let data = try? JSONEncoder().encode(recent) { prefs.set(data, forKey: "recent") }

        let cookies = accounts.cookiesByProvider
        do {
            // 固定请求 320k MP3/AAC：iOS AVAudioPlayer 不解码 FLAC，
            // 「音乐节奏响应」只影响流体脉动，不改变音质以免播放失败。
            let info = try await MusicSources.play(track, quality: "320k", cookies: cookies)
            let secureURL = info.url.hasPrefix("http://") ? "https://" + info.url.dropFirst(7) : info.url
            guard let url = URL(string: secureURL) else { throw SourceError.unavailable("地址无效") }
            var req = URLRequest(url: url)
            info.headers.forEach { req.setValue($0.value, forHTTPHeaderField: $0.key) }
            let data = try await URLSession.shared.data(for: req).0
            guard !data.isEmpty else { throw SourceError.unavailable("音频数据为空") }
            let p = try AVAudioPlayer(data: data)
            p.volume = Float(max(0, min(1, volume)))
            p.isMeteringEnabled = true
            p.delegate = self
            _ = p.prepareToPlay()
            player = p
            _ = p.play()
            playing = true
            position = 0
            duration = p.duration
            startTimer()
            qualityLabel = info.sourceUsed.isEmpty ? info.quality : "\(info.sourceUsed) · \(info.quality)"
            sourceHint = "已切至 \(info.sourceUsed.isEmpty ? "最佳音源" : info.sourceUsed)"
            dominantColor = Self.colorFrom(cover: track.coverURL)
            errorMessage = nil
            Task { await loadLyrics(track) }
        } catch {
            // 若 320k 解码失败，再尝试 128k（部分平台返回不兼容编码）
            if let low = try? await MusicSources.play(track, quality: "128k", cookies: cookies),
               let lurl = URL(string: low.url.hasPrefix("http://") ? "https://" + low.url.dropFirst(7) : low.url),
               let ldata = try? await URLSession.shared.data(for: {
                   var r = URLRequest(url: lurl)
                   low.headers.forEach { r.setValue($0.value, forHTTPHeaderField: $0.key) }
                   return r
               }()).0,
               let lp = try? AVAudioPlayer(data: ldata) {
                lp.isMeteringEnabled = true
                lp.delegate = self
                _ = lp.prepareToPlay()
                player = lp
                _ = lp.play()
                playing = true
                position = 0
                duration = lp.duration
                startTimer()
                qualityLabel = "128k · 降级播放"
                sourceHint = "已切至兼容音质"
                errorMessage = nil
                dominantColor = Self.colorFrom(cover: track.coverURL)
                Task { await loadLyrics(track) }
            } else {
                errorMessage = "播放失败：\(error.localizedDescription)"
                sourceHint = nil
            }
        }
        loading = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            if self?.loading == false { self?.sourceHint = nil }
        }
    }

    private func loadLyrics(_ track: Track) async {
        lyrics = await MusicSources.lyrics(track, cookie: accounts.cookiesByProvider[track.source] ?? [:]) ?? ""
    }

    private static func colorFrom(cover: String) -> Color {
        guard let url = URL(string: cover), let data = try? Data(contentsOf: url),
              let ui = UIImage(data: data) else { return .black }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        let space = CGColorSpaceCreateDeviceRGB()
        if let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                               space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
           let cg = ui.cgImage {
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            let px = ctx.data!.assumingMemoryBound(to: UInt8.self)
            r = CGFloat(px[0]) / 255; g = CGFloat(px[1]) / 255; b = CGFloat(px[2]) / 255
            let lum = 0.299 * r + 0.587 * g + 0.114 * b
            if lum > 0.65 { r *= 0.5; g *= 0.5; b *= 0.5 }
            return Color(red: r, green: g, blue: b).opacity(0.45)
        }
        _ = (r, g, b)
        return .black
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            guard flag else { return }
            if repeatOn { player.currentTime = 0; _ = player.play(); playing = true }
            else { next() }
        }
    }
}
