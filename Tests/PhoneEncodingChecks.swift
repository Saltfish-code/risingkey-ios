import Foundation

@main
struct PhoneEncodingChecks {
    static func main() throws {
        let testKey = "0123456789abcdef"
        for length in [1, 11, 15, 16, 17, 32] {
            let input = String(repeating: "0", count: length)
            guard let encoded = CryptoUtils.aesCBCEncryptWithIVPrefix(input, key: testKey),
                  let base64 = encoded.removingPercentEncoding,
                  let bytes = Data(base64Encoded: base64) else { fatalError("Encoding failed") }
            precondition(bytes.count == 16 + (length / 16 + 1) * 16)
            let decoded = try CryptoUtils.aesCBCCrypt(Data(bytes.dropFirst(16)),
                key: Data(testKey.utf8), iv: Data(bytes.prefix(16)), encrypt: false)
            precondition(decoded == Data(input.utf8))
        }
        precondition(CryptoUtils.aesCBCEncryptWithIVPrefix("0", key: "") == nil)
        // 0.66：ICCE AES-128-CBC/NoPadding + 80 00 填充必须真能加密/解密（此前 sizing 调用误判 kCCSuccess 导致必抛错）
        let zeroKey = Data(repeating: 0, count: 16)
        let zeroIV = Data(repeating: 0, count: 16)
        let block = Data(repeating: 0x11, count: 16)
        let enclosed = try CryptoUtils.aesCBCCryptICCE(block, key: zeroKey, iv: zeroIV, encrypt: true)
        precondition(enclosed.count == 32)
        let opened = try CryptoUtils.aesCBCCryptICCE(enclosed, key: zeroKey, iv: zeroIV, encrypt: false)
        precondition(opened == block)
        print("Phone encoding checks passed")
    }
}
