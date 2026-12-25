import Foundation
import CommonCrypto

/// 按 com.uaes.key.DigitalKeySDK 的蓝牙认证流程复刻。
/// 唯一依赖白盒原生库的一步是把本地钥匙数据里的 ks 解密出来（DoCrypto / bangcle wbsk）；
/// 其余 k2、s1、s2、s3 都是标准 AES-128-CBC/NoPadding + 80 00 填充与 SHA-256。
enum IccdHandshake {

    /// 蓝牙认证 step2：k2 = AES(zeroKey, iv=ks, vrnd||prnd) 的最后 16 字节
    static func deriveK2(ksHex: String, vrnd: Data, prnd: Data) throws -> Data {
        guard let ks = Data(hexStr: ksHex) else { throw IccdError.noSessionKey }
        let zeroKey = Data(repeating: 0, count: 16)
        let enc = try CryptoUtils.aesCBCCryptICCE(vrnd + prnd, key: zeroKey, iv: ks, encrypt: true)
        return Data(enc.suffix(16))
    }

    /// getS1(k2, atc, vrnd, prnd)：cardiv = vrnd||prnd，明文 = TLV 9F36(atc) + TLV 9F37(vrnd)
    static func computeS1(k2: Data, atc: Data = Data(hexStr: "00000001")!,
                          vrnd: Data, prnd: Data) throws -> (s1: Data, cardiv: Data) {
        let cardiv = vrnd + prnd
        let plain = tlv2(0x36, atc) + tlv2(0x37, vrnd)
        let s1 = try CryptoUtils.aesCBCCryptICCE(plain, key: k2, iv: cardiv, encrypt: true)
        return (s1, cardiv)
    }

    /// EMV 两字节标签 9Fxx：9F <subtag> <len> <value>
    private static func tlv2(_ subtag: UInt8, _ value: Data) -> Data {
        Data([0x9F, subtag, UInt8(value.count)]) + value
    }

    /// 认证 step2 发给车的 GetProcessDataResponse TLV（BleAuthManager.sendGetProcessDataResponse）
    static func buildGetProcessDataResponse(keyId: String, prnd: Data,
                                            krHex: String, s1: Data) -> Data {
        let t5A = IccdFramer.tlv(tag: 0x5A, value: Data(repeating: 0, count: 8))
        let t9F3B = tlv2(0x3B, Data(keyId.utf8))
        let t9F3E = tlv2(0x3E, prnd)
        let t9F05 = tlv2(0x05, Data(hexStr: krHex) ?? Data())
        let t73 = IccdFramer.tlv(tag: 0x73, value: s1)
        let inner = t5A + t9F3B + t9F3E + t9F05 + t73
        let t77 = Data([0x77, UInt8(inner.count)]) + inner
        let body = Data(hexStr: "000100")! + Data([0x01, UInt8(t77.count + 2)]) + t77 + Data(hexStr: "9000")!
        return body
    }

    /// 认证 step3：用车端 s2 解出 readerAuthParameter，SHA-256 后用 k2 加密作为 AuthResponse
    static func buildAuthResponse(fromEncryptedS2 s2: Data, k2: Data, cardiv: Data) throws -> Data {
        let decrypted = try CryptoUtils.aesCBCCryptICCE(s2, key: k2, iv: cardiv, encrypt: false)
        guard decrypted.count >= 42 else { throw IccdError.noSessionKey }
        let readerAuth = decrypted[10..<42]
        var sha = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        readerAuth.withUnsafeBytes { buf in
            _ = CC_SHA256(buf.baseAddress, CC_LONG(readerAuth.count), &sha)
        }
        let s3 = try CryptoUtils.aesCBCCryptICCE(Data(sha), key: k2, iv: cardiv, encrypt: true)
        let inner = IccdFramer.tlv(tag: 0x77, value: s3) + Data(hexStr: "000100")! + Data(hexStr: "9000")!
        return Data([0x01, UInt8(inner.count)]) + inner
    }
}
