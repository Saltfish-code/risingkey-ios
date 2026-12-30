import Foundation
import CommonCrypto

/// 按 com.uaes.key.DigitalKeySDK / BleAuthManager / CommandCenter 复刻的 ICCE 蓝牙认证。
/// 关键点：downloadKey 返回的 ActiveKeyJson 里 ks 直接就是 16 字节十六进制 IV 种子，
/// k2 用「全零 AES-128 密钥 + iv=ks」加密 vrnd||prnd 取后 16 字节得到；
/// 整个认证链只依赖标准 AES-128-CBC/NoPadding + 80 00 填充与 SHA-256，不需要白盒 so。
final class IccdHandshake {

    private var ksHex: String
    private var keyId: String
    private var krHex: String
    var vrnd: Data?
    var prnd: Data?
    var k2: Data?
    var cardiv: Data?
    var authenticated = false

    init(ksHex: String, keyId: String, krHex: String) {
        self.ksHex = ksHex
        self.keyId = keyId
        self.krHex = krHex
    }

    /// 0.86：仅供 KeyVault 在本机 Keychain 持久化恢复，不写日志/摘要。
    var keyMaterial: (ks: String, kr: String) { (ksHex, krHex) }

    /// EMV 两字节标签 9Fxx：9F <subtag> <len> <value>
    private static func tlv2(_ subtag: UInt8, _ value: Data) -> Data {
        Data([0x9F, subtag, UInt8(value.count)]) + value
    }

    private static func sha256(_ data: Data) -> Data {
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { buf in
            _ = CC_SHA256(buf.baseAddress, CC_LONG(data.count), &digest)
        }
        return Data(digest)
    }

    /// 收到车端 msgId=01 cmdId=01 的 APDU（含 80CA / 8080 前缀）时调用。
    /// 返回需要发回车的 APDU payload，以及认证是否已最后完成。
    func handleCarAPDU(_ apduHex: String) throws -> (payload: Data, done: Bool) {
        // Incoming payload is [01 01] + 外层 [type][len][value]（官方 d.b.d 解包）+ APDU。
        var apdu = apduHex.uppercased()
        if apdu.hasPrefix("0101") { apdu = String(apdu.dropFirst(4)) }
        if !apdu.hasPrefix("80CA") && !apdu.hasPrefix("8080"),
           let wrapped = Data(hexStr: apdu),
           let value = IccdFramer.unwrapOuterTLV(wrapped) {
            apdu = value.hexString.uppercased()
        }
        guard apdu.count >= 10 else { throw IccdError.noSessionKey }
        let tag = String(apdu.prefix(4))
        let bodyHex = String(apdu.dropFirst(10))

        if tag == "80CA" {
            // Step 1：GetProcessDataRequest，TLV 9F37 里是车端 vrnd
            guard let body = Data(hexStr: bodyHex) else { throw IccdError.noSessionKey }
            guard let vrnd = parseTag9F37(body) else { throw IccdError.noSessionKey }
            let prnd = Self.randomBytes(8)
            self.vrnd = vrnd
            self.prnd = prnd

            let k2 = try Self.deriveK2(ksHex: ksHex, vrnd: vrnd, prnd: prnd)
            let cardiv = vrnd + prnd
            self.k2 = k2
            self.cardiv = cardiv
            let s1 = try Self.computeS1(k2: k2, vrnd: vrnd, cardiv: cardiv)
            let payload = try Self.buildGetProcessDataResponse(keyId: keyId, prnd: prnd, krHex: krHex, s1: s1)
            return (payload, false)
        }

        if tag == "8080" {
            // Step 2：AuthRequest，TLV 77 的值去掉 000100 前缀后是 s2（docs/04）。
            guard let body = Data(hexStr: bodyHex), body.count >= 4 else { throw IccdError.noSessionKey }
            guard let k2 = k2, let cardiv = cardiv, let vrnd = vrnd else { throw IccdError.noSessionKey }
            var value = body
            if body[0] == 0x77, body.count >= 2, Int(body[1]) + 2 <= body.count {
                value = Data(body[2..<(2 + Int(body[1]))])
            }
            var s2 = value.starts(with: [0x00, 0x01, 0x00]) ? Data(value.dropFirst(3)) : value
            if s2.count % 16 != 0 {
                // Fallbacks seen in official implementations: full TLV value, or skip 2 bytes.
                if value.count % 16 == 0 { s2 = value }
                else if value.count > 2, Data(value.dropFirst(2)).count % 16 == 0 { s2 = Data(value.dropFirst(2)) }
            }
            guard s2.count % 16 == 0, !s2.isEmpty else { throw IccdError.noSessionKey }
            let payload = try Self.buildAuthResponse(s2: s2, k2: k2, cardiv: cardiv, vrnd: vrnd)
            authenticated = true
            return (payload, true)
        }

        throw IccdError.noSessionKey
    }

    private func parseTag9F37(_ data: Data) -> Data? {
        var i = 0
        while i + 3 <= data.count {
            if data[i] == 0x9F && data[i + 1] == 0x37 {
                let len = Int(data[i + 2])
                guard i + 3 + len <= data.count else { return nil }
                return data[(i + 3)..<(i + 3 + len)]
            }
            if data[i] == 0x9F && i + 3 < data.count {
                i += 3 + Int(data[i + 2])
            } else if i + 2 <= data.count {
                i += 2 + Int(data[i + 1])
            } else { break }
        }
        return nil
    }

    private static func randomBytes(_ count: Int) -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes)
    }

    /// k2 = AES-128-CBC/NoPadding+80 填充(key=ks, iv=全零 16 字节, data=vrnd||prnd) 的最后 16 字节。
    /// 官方 DigitalKeySDK.getK2 调用 AESUtils.aes128_cbc_encrypt(vrnd||prnd, new byte[16], ks)；
    /// AESUtils 的方法签名参数顺序为 (data, iv, key)，所以 key=ks、iv=zero16（0.66 之前 key/iv 写反，
    /// 导致 step1 回包 s1 错、车端不继续发 Step2）。0.67 修正。
    static func deriveK2(ksHex: String, vrnd: Data, prnd: Data) throws -> Data {
        guard let ks = Data(hexStr: ksHex), ks.count == 16 else { throw IccdError.noSessionKey }
        let zeroIV = Data(repeating: 0, count: 16)
        let enc = try CryptoUtils.aesCBCCryptICCE(vrnd + prnd, key: ks, iv: zeroIV, encrypt: true)
        return Data(enc.suffix(16))
    }

    /// getS1：cardiv = vrnd||prnd，明文 = TLV 9F36(atc) + TLV 9F37(vrnd)
    static func computeS1(k2: Data, atc: Data = Data(hexStr: "00000001")!,
                          vrnd: Data, cardiv: Data) throws -> Data {
        let plain = tlv2(0x36, atc) + tlv2(0x37, vrnd)
        return try CryptoUtils.aesCBCCryptICCE(plain, key: k2, iv: cardiv, encrypt: true)
    }

    /// GetProcessDataResponse（官方 DigitalKeySDK:1836 + CommandCenter.createGetProcessDataResponseCmd）
    /// 官方把 SP_CAR_KEY_ID 字符串用 HexUtils.hexStringToBytes 解码后放进 TLV 9F3B（不是 UTF-8/ASCII）；
    /// krHex 字节数 > 127 时 9F05、TLV77 和 APDU 长度字段改用 0x81 长格式（官方用 byte 强转，数值须 <= 255）。
    static func buildGetProcessDataResponse(keyId: String, prnd: Data,
                                            krHex: String, s1: Data) throws -> Data {
        let keyIdBytes: Data
        if keyId.count % 2 == 0, keyId.allSatisfy({ $0.isHexDigit }), let decoded = Data(hexStr: keyId) {
            keyIdBytes = decoded
        } else {
            keyIdBytes = Data(keyId.utf8)
        }
        let kr = Data(hexStr: krHex) ?? Data()
        guard keyIdBytes.count <= 127, kr.count <= 255, s1.count <= 127 else { throw IccdError.noSessionKey }
        let t5A = IccdFramer.tlv(tag: 0x5A, value: Data(repeating: 0, count: 8))
        let t9F3B = tlv2(0x3B, keyIdBytes)
        let t9F3E = tlv2(0x3E, prnd)
        let longKR = kr.count > 127
        let t9F05 = longKR ? Data([0x9F, 0x05, 0x81, UInt8(kr.count)]) + kr : tlv2(0x05, kr)
        let t73 = IccdFramer.tlv(tag: 0x73, value: s1)
        let inner = t5A + t9F3B + t9F3E + t9F05 + t73
        guard inner.count <= 255 else { throw IccdError.noSessionKey }
        let t77 = longKR ? Data([0x77, 0x81, UInt8(inner.count)]) + inner : Data([0x77, UInt8(inner.count)]) + inner
        let tail = t77 + Data([0x90, 0x00])
        guard tail.count <= 255 else { throw IccdError.noSessionKey }
        let lenField: Data = tail.count > 127 ? Data([0x01, 0x81, UInt8(tail.count)]) : Data([0x01, UInt8(tail.count)])
        return Data([0x00, 0x01, 0x00]) + lenField + tail
    }

    /// AuthResponse（DigitalKeySDK 1783-1787 + CommandCenter.createAuthResponseCmd）
    static func buildAuthResponse(s2: Data, k2: Data, cardiv: Data, vrnd: Data) throws -> Data {
        let decrypted = try CryptoUtils.aesCBCCryptICCE(s2, key: k2, iv: cardiv, encrypt: false)
        guard decrypted.count >= 42 else { throw IccdError.noSessionKey }
        let readerAuth = decrypted[10..<42]
        let sha = sha256(tlv2(0x0A, Data(readerAuth)) + tlv2(0x37, vrnd))
        let s3 = try CryptoUtils.aesCBCCryptICCE(sha, key: k2, iv: cardiv, encrypt: true)
        let t77 = Data([0x77, UInt8(s3.count)]) + s3
        let apdu = Data(hexStr: "000100")! + Data([0x01, UInt8(t77.count + 2)]) + t77 + Data(hexStr: "9000")!
        return apdu
    }
}
