import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

actor Flag {
    var subscribed = false
    var error: String = ""
    func setSubscribed() { subscribed = true }
    func setError(_ e: String) { error = e }
    func get() -> (Bool, String) { (subscribed, error) }
}

@main
struct QQLoginProbe {
    static func main() async {
        do {
            let qr = try await QQMusicAppLogin.createQR()
            print("qr created id=\(qr.id.prefix(8))… png=\(qr.image.count)B")
            let flag = Flag()
            let task = Task {
                do {
                    _ = try await QQMusicAppLogin.wait(qr, onSubscribed: {
                        Task { await flag.setSubscribed() }
                    }, onScanned: {})
                } catch {
                    await flag.setError(error.localizedDescription)
                }
            }
            var ok = false
            for _ in 0..<60 {
                try? await Task.sleep(nanoseconds: 250_000_000)
                let (s, e) = await flag.get()
                if s { ok = true; break }
                if !e.isEmpty { print("error: \(e)"); break }
            }
            task.cancel()
            print(ok ? "MQTT SUBSCRIBE OK" : "MQTT SUBSCRIBE FAILED")
            exit(ok ? 0 : 1)
        } catch {
            print("QR create failed: \(error)")
            exit(1)
        }
    }
}
