import Foundation
import CommonCrypto
import Security

enum CryptoError: LocalizedError {
    case invalidKeyOrIV
    var errorDescription: String? { "AES 密钥或 IV 必须是 16 字节，或加密失败" }
}

enum CryptoUtils {

    // MARK: - 基础摘要与 HMAC

    static func sha256(_ text: String) -> String {
        let data = Data(text.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { buf in
            _ = CC_SHA256(buf.baseAddress, CC_LONG(data.count), &digest)
        }
        return Data(digest).hex
    }

    static func md5Hex(_ text: String) -> String {
        let data = Data(text.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_MD5_DIGEST_LENGTH))
        data.withUnsafeBytes { buf in
            _ = CC_MD5(buf.baseAddress, CC_LONG(data.count), &digest)
        }
        return Data(digest).hex
    }

    static func hmacSHA256(key: String, message: String) -> Data {
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        CCHmac(CCHmacAlgorithm(kCCHmacAlgSHA256), key, key.utf8.count,
               message, message.utf8.count, &digest)
        return Data(digest)
    }

    static func hmacSHA256Hex(key: String, message: String) -> String {
        hmacSHA256(key: key, message: message).hex
    }

    // MARK: - AES-128-CBC（C0452c.I000：随机 IV 前缀 + Base64 + URL 编码）

    static func aesCBCEncryptWithIVPrefix(_ plain: String, key: String) -> String? {
        guard let keyData = key.data(using: .utf8), keyData.count == 16 else { return nil }
        var iv = [UInt8](repeating: 0, count: kCCBlockSizeAES128)
        guard SecRandomCopyBytes(kSecRandomDefault, iv.count, &iv) == errSecSuccess else { return nil }
        guard let cipher = aesCBCEncrypt(Data(plain.utf8), key: keyData, iv: Data(iv)) else { return nil }
        var out = Data(iv)
        out.append(cipher)
        let b64 = out.base64EncodedString()
        return b64.addingPercentEncoding(withAllowedCharacters: .alphanumerics
            .union(CharacterSet(charactersIn: "-_.~")))
    }

    /// ICCE 专用 AES-128-CBC/NoPadding + 80 00 填充（com.uaes.key.utils.AESUtils）
    static func aesCBCCryptICCE(_ data: Data, key: Data, iv: Data, encrypt: Bool) throws -> Data {
        guard key.count == 16, iv.count == 16 else { throw CryptoError.invalidKeyOrIV }
        if encrypt {
            var padded = data
            padded.append(0x80)
            while padded.count % 16 != 0 { padded.append(0x00) }
            return try aesCBCNoPadding(padded, key: key, iv: iv, encrypt: true)
        } else {
            let out = try aesCBCNoPadding(data, key: key, iv: iv, encrypt: false)
            if let idx = out.lastIndex(of: 0x80) { return out[out.startIndex..<idx] }
            return out
        }
    }

    private static func aesCBCNoPadding(_ data: Data, key: Data, iv: Data, encrypt: Bool) throws -> Data {
        let op = encrypt ? CCOperation(kCCEncrypt) : CCOperation(kCCDecrypt)
        var outLen = 0
        let status = data.withUnsafeBytes { inBuf in
            key.withUnsafeBytes { keyBuf in
                iv.withUnsafeBytes { ivBuf in
                    CCCrypt(op, CCAlgorithm(kCCAlgorithmAES), CCOptions(0),
                            keyBuf.baseAddress, key.count, ivBuf.baseAddress,
                            inBuf.baseAddress, data.count, nil, 0, &outLen)
                }
            }
        }
        guard status == kCCSuccess else { throw CryptoError.invalidKeyOrIV }
        let out = NSMutableData(length: outLen)
        guard let outData = out else { throw CryptoError.invalidKeyOrIV }
        let status2 = data.withUnsafeBytes { inBuf in
            key.withUnsafeBytes { keyBuf in
                iv.withUnsafeBytes { ivBuf in
                    CCCrypt(op, CCAlgorithm(kCCAlgorithmAES), CCOptions(0),
                            keyBuf.baseAddress, key.count, ivBuf.baseAddress,
                            inBuf.baseAddress, data.count, outData.mutableBytes, outLen, &outLen)
                }
            }
        }
        guard status2 == kCCSuccess else { throw CryptoError.invalidKeyOrIV }
        return Data(bytes: outData.bytes, count: outLen)
    }

    /// 通用 AES-128-CBC（ICCE 命令体加解密，key=k2，iv=iv/vrnd/prnd）
    static func aesCBCCrypt(_ data: Data, key: Data, iv: Data, encrypt: Bool) throws -> Data {
        guard key.count == 16, iv.count == 16 else { throw CryptoError.invalidKeyOrIV }
        let op = encrypt ? CCOperation(kCCEncrypt) : CCOperation(kCCDecrypt)
        var outLen = 0
        let status = data.withUnsafeBytes { inBuf in
            key.withUnsafeBytes { keyBuf in
                iv.withUnsafeBytes { ivBuf in
                    CCCrypt(op, CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionPKCS7Padding),
                            keyBuf.baseAddress, key.count, ivBuf.baseAddress,
                            inBuf.baseAddress, data.count, nil, 0, &outLen)
                }
            }
        }
        guard status == kCCSuccess else { throw CryptoError.invalidKeyOrIV }
        let out = NSMutableData(length: outLen)
        guard let outData = out else { throw CryptoError.invalidKeyOrIV }
        let status2 = data.withUnsafeBytes { inBuf in
            key.withUnsafeBytes { keyBuf in
                iv.withUnsafeBytes { ivBuf in
                    CCCrypt(op, CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionPKCS7Padding),
                            keyBuf.baseAddress, key.count, ivBuf.baseAddress,
                            inBuf.baseAddress, data.count, outData.mutableBytes, outLen, &outLen)
                }
            }
        }
        guard status2 == kCCSuccess else { throw CryptoError.invalidKeyOrIV }
        return Data(bytes: outData.bytes, count: outLen)
    }

    private static func aesCBCEncrypt(_ data: Data, key: Data, iv: Data) -> Data? {
        var outLen = 0
        let status = data.withUnsafeBytes { inBuf in
            key.withUnsafeBytes { keyBuf in
                iv.withUnsafeBytes { ivBuf in
                    CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyBuf.baseAddress, key.count, ivBuf.baseAddress,
                            inBuf.baseAddress, data.count,
                            nil, 0, &outLen)
                }
            }
        }
        guard status == kCCSuccess else { return nil }
        let out = NSMutableData(length: outLen)
        guard let outData = out else { return nil }
        let status2 = data.withUnsafeBytes { inBuf in
            key.withUnsafeBytes { keyBuf in
                iv.withUnsafeBytes { ivBuf in
                    CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyBuf.baseAddress, key.count, ivBuf.baseAddress,
                            inBuf.baseAddress, data.count,
                            outData.mutableBytes, outLen, &outLen)
                }
            }
        }
        guard status2 == kCCSuccess else { return nil }
        return Data(bytes: outData.bytes, count: outLen)
    }

    // MARK: - 作者后台 rk-enc-v1 加密与签名（o0/llI0.java）

    /// 请求体加密：keystream = HMAC-SHA256(secret, "rk-enc-v1\n<ts>\n<nonce>")
    /// 每 32 字节块用 HMAC-SHA256(keystream, UInt32BE(counter)) 生成流密钥后异或。
    static func rkEncrypt(_ plainJSON: String, secret: String, ts: String, nonce: String) -> String {
        let streamKey = hmacSHA256(key: secret, message: "rk-enc-v1\n\(ts)\n\(nonce)")
        let plain = [UInt8](Data(plainJSON.utf8))
        var out = [UInt8](repeating: 0, count: plain.count)
        var counter: UInt32 = 0
        var pos = 0
        while pos < plain.count {
            let c = counter.bigEndian
            let counterBytes = Data([UInt8(c >> 24), UInt8(c >> 16), UInt8(c >> 8), UInt8(c)])
            let bytes = [UInt8](hmacSHA256Data(key: streamKey, message: counterBytes))
            for j in 0..<min(32, plain.count - pos) {
                out[pos + j] = plain[pos + j] ^ bytes[j]
            }
            pos += 32
            counter &+= 1
        }
        return Data(out).base64EncodedString()
    }

    static func hmacSHA256Data(key: Data, message: Data) -> Data {
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        key.withUnsafeBytes { k in
            message.withUnsafeBytes { m in
                CCHmac(CCHmacAlgorithm(kCCHmacAlgSHA256), k.baseAddress, k.count,
                       m.baseAddress, m.count, &digest)
            }
        }
        return Data(digest)
    }

    /// X-RK-Sign = HMAC-SHA256(secret, "<ts>\n<nonce>\n<cipherBase64>") 小写十六进制
    static func rkSign(secret: String, ts: String, nonce: String, cipher: String) -> String {
        hmacSHA256Hex(key: secret, message: "\(ts)\n\(nonce)\n\(cipher)")
    }

    static func rkRespSign(secret: String, nonce: String, body: String) -> String {
        hmacSHA256Hex(key: secret, message: "\(nonce)\n\(body)")
    }

    static func randomNonce(length: Int = 20) -> String {
        let alphabet = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        var bytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return String(bytes.map { alphabet[Int($0) % alphabet.count] })
    }

    static func randomUUID() -> String {
        UUID().uuidString.lowercased()
    }

    /// 白盒 UUID：deviceId 去横线小写并补齐 32 位（o0/C0727hK.java）
    static func whiteBoxUUID(deviceId: String) -> String {
        let cleaned = deviceId.replacingOccurrences(of: "-", with: "").lowercased()
        return cleaned.count >= 32 ? String(cleaned.prefix(32)) : cleaned + String(repeating: "0", count: 32 - cleaned.count)
    }
}

extension Data {
    var hex: String {
        map { String(format: "%02x", $0) }.joined()
    }
}
