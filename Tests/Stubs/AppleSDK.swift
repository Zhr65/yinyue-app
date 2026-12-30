/// UIKit / CoreImage / AVFoundation / CommonCrypto 最小类型存根（仅 Windows 类型检查用）。
import Foundation
import FoundationNetworking

public class CGImage {}
public class UIImage {
    public var size: CGSize { CGSize(width: 0, height: 0) }
    public var cgImage: Any? { nil }
    public init() {}
    public init?(data: Data) {}
    public init(cgImage: CGImage) {}
}
public class UIPasteboard {
    public static nonisolated(unsafe) let general = UIPasteboard()
    public var string: String?
}
public class UIColor {
    public init(white: Double, alpha: Double = 1) {}
}
public enum UIUserInterfaceIdiom { case phone, pad }
public class UIDevice {
    public static nonisolated(unsafe) let current = UIDevice()
    public var userInterfaceIdiom: UIUserInterfaceIdiom = .phone
}
public enum UIApplication {}
public class UIView {}

public class CIFilter {
    public init?(name: String) {}
    public func setValue(_ value: Any?, forKey key: String) {}
    public var outputImage: CIImage? { nil }
}
public class CIImage {
    public var extent: CGRect { CGRect(x: 0, y: 0, width: 0, height: 0) }
    public func transformed(by: Any) -> CIImage { self }
}
public class CIContext {
    public init(options: Any? = nil) {}
    public func createCGImage(_ image: CIImage, from rect: CGRect) -> CGImage? { nil }
}
public extension UIImage {
    convenience init(ciImage: CIImage) { self.init() }
}
public struct CGAffineTransform {
    public init(scaleX: CGFloat, y: CGFloat) {}
}
public enum CGImageAlphaInfo: UInt32 { case premultipliedLast = 1 }
public enum CGInterpolationQuality { case high, low, none, medium }
public func CGColorSpaceCreateDeviceRGB() -> Any { Any.self }
public enum CGColorSpace {
    public static func createDeviceRGB() -> Any { Any.self }
}
public class CGContext {
    public var data: UnsafeMutableRawPointer? { nil }
    public var interpolationQuality: CGInterpolationQuality = .high
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: Any, bitmapInfo: UInt32) {}
    public func draw(_ image: Any, in rect: CGRect) {}
}

public enum AVAudioSessionCategory { case playback }
public enum AVAudioSessionMode { case `default` }
public class AVAudioSession {
    public static func sharedInstance() -> AVAudioSession { AVAudioSession() }
    public func setCategory(_ category: AVAudioSessionCategory, mode: AVAudioSessionMode) throws {}
    public func setActive(_ active: Bool) throws {}
}
public protocol AVAudioPlayerDelegate: AnyObject {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool)
}
public class AVAudioPlayer {
    public var isPlaying: Bool = false
    public var duration: TimeInterval = 0
    public var currentTime: TimeInterval = 0
    public var isMeteringEnabled: Bool = false
    public var volume: Float = 1.0
    public func updateMeters() {}
    public func averagePower(forChannel channel: Int) -> Float { 0 }
    public weak var delegate: AVAudioPlayerDelegate?
    public init(data: Data) throws {}
    public func prepareToPlay() -> Bool { true }
    public func play() -> Bool { true }
    public func pause() {}
}

public func CCCrypt(_ operation: UInt32, _ algorithm: UInt32, _ options: UInt32,
                    _ key: UnsafeRawPointer?, _ keyLength: Int, _ iv: UnsafeRawPointer?,
                    _ dataIn: UnsafeRawPointer?, _ dataInLength: Int,
                    _ dataOut: UnsafeMutableRawPointer, _ dataOutAvailable: Int,
                    _ dataOutMoved: UnsafeMutablePointer<Int>) -> Int32 { 0 }
public let kCCEncrypt: UInt32 = 0, kCCAlgorithmAES: UInt32 = 0
public let kCCOptionPKCS7Padding: UInt32 = 1, kCCOptionECBMode: UInt32 = 2
public let kCCBlockSizeAES128 = 16, kCCSuccess: Int32 = 0
public typealias CCOptions = UInt32
public typealias CCOperation = UInt32
public typealias CCAlgorithm = UInt32
public typealias CC_LONG = UInt32
public typealias CCCryptorStatus = Int32
public let CC_MD5_DIGEST_LENGTH: Int32 = 16
public func CC_MD5(_ data: UnsafeRawPointer?, _ len: UInt32, _ digest: UnsafeMutablePointer<UInt8>) -> UnsafeMutablePointer<UInt8>? { digest }


