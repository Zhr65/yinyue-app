import Foundation
import CommonCrypto

/// 网易云 weapi / eapi 纯 Swift 实现（移植自 Coda NeteaseCrypto.swift + 逆向常量）。
enum NeteaseCrypto {
    private static let weapiKey = "0CoJUm6Qyw8W8jud"
    private static let weapiIV = "0102030405060708"
    private static let eapiKey = "e82ckenh8dichen8"
    private static let modulusHex =
        "e0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424d813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7"

    static func weapi(_ payload: [String: Any]) -> [String: String] {
        let data = (try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])) ?? Data()
        let secret = randomBase62(16)
        let first = aesCBC(data, key: weapiKey, iv: weapiIV)!
        let firstB64 = first.base64EncodedData()
        let outer = aesCBC(firstB64, key: secret, iv: weapiIV)!
        let rev = Array(secret.utf8).reversed()
        let encSecKey = rsaNoPadding(Data(rev))
        return ["params": outer.base64EncodedString(), "encSecKey": encSecKey]
    }

    static func eapi(_ path: String, _ payload: [String: Any]) -> String {
        let text = String(data: (try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])) ?? Data(), encoding: .utf8) ?? "{}"
        let digest = md5("nobody\(path)use\(text)md5forencrypt")
        let plain = "\(path)-36cd479b6b5-\(text)-36cd479b6b5-\(digest)"
        let cipher = aesECB(Data(plain.utf8), key: eapiKey)!
        return cipher.map { String(format: "%02X", $0) }.joined()
    }

    // MARK: -

    private static func randomBase62(_ n: Int) -> String {
        let chars = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        return String((0..<n).map { _ in chars.randomElement()! })
    }

    private static func md5(_ s: String) -> String {
        let d = Data(s.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_MD5_DIGEST_LENGTH))
        _ = d.withUnsafeBytes { CC_MD5($0.baseAddress, CC_LONG(d.count), &digest) }
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func aesCBC(_ data: Data, key: String, iv: String) -> Data? {
        aes(data, key: key, iv: iv, options: CCOptions(kCCOptionPKCS7Padding))
    }

    private static func aesECB(_ data: Data, key: String) -> Data? {
        aes(data, key: key, iv: nil, options: CCOptions(kCCOptionPKCS7Padding | kCCOptionECBMode))
    }

    private static func aes(_ data: Data, key: String, iv: String?, options: CCOptions) -> Data? {
        let keyBytes = Array(key.utf8)
        var out = [UInt8](repeating: 0, count: data.count + Int(kCCBlockSizeAES128))
        var written = 0
        let status: CCCryptorStatus = data.withUnsafeBytes { db in
            if let iv, let ib = iv.data(using: .utf8) {
                return ib.withUnsafeBytes { ibp in
                    keyBytes.withUnsafeBytes { kb in
                        CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES),
                                options, kb.baseAddress, keyBytes.count, ibp.baseAddress,
                                db.baseAddress, data.count, &out, out.count, &written)
                    }
                }
            }
            return keyBytes.withUnsafeBytes { kb in
                CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES),
                        options, kb.baseAddress, keyBytes.count, nil,
                        db.baseAddress, data.count, &out, out.count, &written)
            }
        }
        guard status == kCCSuccess else { return nil }
        return Data(out.prefix(written))
    }

    /// 无填充大整数幂：pow(reversed_secret, 65537) mod modulus，256 位十六进制。
    private static func rsaNoPadding(_ data: Data) -> String {
        rsaNoPaddingForTest(data)
    }

    /// 内部实现（测试可见）。
    static func rsaNoPaddingForTest(_ data: Data) -> String {
        let n = BigInt(hex: modulusHex)
        let base = BigInt(bytes: [UInt8](data))
        var result = BigInt.one
        var b = base
        var e = 65537
        while e > 0 {
            if (e & 1) == 1 { result = (result * b).mod(n) }
            b = (b * b).mod(n)
            e >>= 1
        }
        return result.hex(paddedTo: 256)
    }
}

/// 最小大整数（只用于 256 位 RSA 无填充幂）。
private struct BigInt {
    var limbs: [UInt32]   // little endian base 2^32

    static let one = BigInt(limbs: [1])

    init(limbs: [UInt32]) {
        self.limbs = limbs.isEmpty ? [0] : limbs
    }

    init(hex: String) {
        var bytes = [UInt8]()
        var s = hex
        if s.count % 2 == 1 { s = "0" + s }
        var i = s.startIndex
        while i < s.endIndex {
            let j = s.index(i, offsetBy: 2)
            bytes.append(UInt8(s[i..<j], radix: 16) ?? 0)
            i = j
        }
        self.init(bytes: bytes)
    }

    /// 入参按大端字节序解释（与 Python int.from_bytes(..., 'big') 一致）。
    init(bytes: [UInt8]) {
        let little = Array(bytes.reversed())
        var l = [UInt32]()
        var i = 0
        while i < little.count {
            var v: UInt32 = 0
            for k in 0..<4 where i + k < little.count {
                v |= UInt32(little[i + k]) << UInt32(8 * k)
            }
            l.append(v)
            i += 4
        }
        self.init(limbs: l)
    }

    private func shiftedLeft(_ shift: Int) -> [UInt32] {
        let wordShift = shift / 32
        let bitShift = shift % 32
        var out = [UInt32](repeating: 0, count: limbs.count + wordShift + 1)
        for i in 0..<limbs.count {
            out[i + wordShift] |= limbs[i] << UInt32(bitShift)
            if bitShift > 0 {
                out[i + wordShift + 1] |= limbs[i] >> UInt32(32 - bitShift)
            }
        }
        return out
    }

    func mod(_ m: BigInt) -> BigInt {
        // 长除：先按位宽对齐，再在必要时降一档，保证 sub <= rem。
        var rem = BigInt(limbs: limbs).trimmed
        let mBits = m.bitWidth
        guard mBits > 0 else { return BigInt(limbs: [0]) }
        while rem.bitWidth >= mBits {
            var shift = rem.bitWidth - mBits
            var sub = m.shiftedLeft(shift)
            if BigInt(limbs: sub).trimmed > rem, shift > 0 {
                shift -= 1
                sub = m.shiftedLeft(shift)
            }
            if BigInt(limbs: sub).trimmed > rem { break }
            var borrow: Int64 = 0
            var out = [UInt32](repeating: 0, count: max(rem.limbs.count, sub.count))
            for i in 0..<out.count {
                let a = i < rem.limbs.count ? Int64(rem.limbs[i]) : 0
                let b = i < sub.count ? Int64(sub[i]) : 0
                let d = a - b - borrow
                if d < 0 {
                    out[i] = UInt32(truncatingIfNeeded: d &+ (1 << 32))
                    borrow = 1
                } else {
                    out[i] = UInt32(truncatingIfNeeded: d)
                    borrow = 0
                }
            }
            rem = BigInt(limbs: out).trimmed
        }
        return rem
    }

    static func > (lhs: BigInt, rhs: BigInt) -> Bool {
        if lhs.limbs.count != rhs.limbs.count {
            return lhs.limbs.count > rhs.limbs.count
        }
        for i in stride(from: lhs.limbs.count - 1, through: 0, by: -1) {
            if lhs.limbs[i] != rhs.limbs[i] { return lhs.limbs[i] > rhs.limbs[i] }
        }
        return false
    }

    static func * (lhs: BigInt, rhs: BigInt) -> BigInt {
        var out = [UInt32](repeating: 0, count: lhs.limbs.count + rhs.limbs.count)
        for (i, a) in lhs.limbs.enumerated() {
            var carry: UInt64 = 0
            for (j, b) in rhs.limbs.enumerated() {
                let cur = UInt64(out[i + j]) + UInt64(a) * UInt64(b) + carry
                out[i + j] = UInt32(truncatingIfNeeded: cur)
                carry = cur >> 32
            }
            var k = i + rhs.limbs.count
            while carry > 0 && k < out.count {
                let cur = UInt64(out[k]) + carry
                out[k] = UInt32(truncatingIfNeeded: cur)
                carry = cur >> 32
                k += 1
            }
        }
        return BigInt(limbs: out).trimmed
    }

    var trimmed: BigInt {
        var l = limbs
        while l.count > 1 && l.last == 0 { l.removeLast() }
        return BigInt(limbs: l)
    }

    var bitWidth: Int {
        guard let last = limbs.last, last != 0 else { return 0 }
        return (limbs.count - 1) * 32 + (32 - last.leadingZeroBitCount)
    }

    func hex(paddedTo chars: Int) -> String {
        var s = ""
        for l in limbs.reversed() { s += String(format: "%08x", l) }
        while s.count < chars { s = "0" + s }
        return String(s.suffix(chars))
    }
}
