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
        print("Phone encoding checks passed")
    }
}
