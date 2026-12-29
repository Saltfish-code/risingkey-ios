import Foundation

/// E18 修订：引导页与诊断页共用同一份现场口径，避免前后矛盾；仅固定文案，不收真实配对码。
enum PairingNotice {
    static let policy = "若出现 iOS 系统配对弹窗：核对数字一致或系统直接确认时，可按系统提示确认一次；要求输入配对码时，只手动输入系统或车机明确显示的本次码一次（App 不读取、不代填、不自动输入、不猜码）；出现替换/解绑/覆盖提示立即取消并停止；失败或码失效不重试。"
    static let record = "本轮结束后在下方「弹窗目视补充」记录弹窗类型，并按实际操作在「弹窗细节补记」选择「已手动确认」「已输入一次」「取消未输入」等固定类别（不收配对码）；未补记不等于未弹出，补记不改变首因或认证结论。"
    static let codePrivacy = "配对码仅在「引导页」按官方算法在本机内存临时计算，默认用圆点遮挡；点按「显示配对码」后显示 15 秒并自动隐藏，进入后台、离开页面或换轮立即遮挡；不写入日志、摘要或磁盘，不复制、不保存，不自动朗读数字，也不代填系统弹窗。"
}

/// E18：官方 UAES Android SDK `com.uaes.key.utils.AlgorithmUtil`（classes38.dex）的纯 Swift 等价实现。
/// 仅在本机内存计算，供引导页默认遮挡、手动点按后临时显示配对码；不写日志、不写入安全摘要或磁盘、不自动朗读、不自动输入系统弹窗、不改变认证流程。
enum PairingCode {

    // MARK: - 纯 Swift SHA-256（Apple / Linux 通用，离线用例可在 Linux Swift 6 运行）

    private static let k: [UInt32] = [
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
    ]

    private static func rotr(_ value: UInt32, _ bits: UInt32) -> UInt32 {
        (value >> bits) | (value << (32 - bits))
    }

    static func sha256(_ input: [UInt8]) -> [UInt8] {
        var h: [UInt32] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                           0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
        var message = input
        let bitLength = UInt64(input.count) * 8
        message.append(0x80)
        while message.count % 64 != 56 { message.append(0) }
        var shift: UInt64 = 56
        while true {
            message.append(UInt8((bitLength >> shift) & 0xff))
            if shift == 0 { break }
            shift -= 8
        }
        var w = [UInt32](repeating: 0, count: 64)
        var chunk = 0
        while chunk < message.count {
            for i in 0..<16 {
                let j = chunk + i * 4
                w[i] = (UInt32(message[j]) << 24) | (UInt32(message[j + 1]) << 16)
                    | (UInt32(message[j + 2]) << 8) | UInt32(message[j + 3])
            }
            for i in 16..<64 {
                let s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3)
                let s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10)
                w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
            }
            var a = h[0], b = h[1], c = h[2], d = h[3]
            var e = h[4], f = h[5], g = h[6], hh = h[7]
            for i in 0..<64 {
                let s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
                let ch = (e & f) ^ (~e & g)
                let temp1 = hh &+ s1 &+ ch &+ k[i] &+ w[i]
                let s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
                let maj = (a & b) ^ (a & c) ^ (b & c)
                let temp2 = s0 &+ maj
                hh = g; g = f; f = e; e = d &+ temp1
                d = c; c = b; b = a; a = temp1 &+ temp2
            }
            h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d
            h[4] = h[4] &+ e; h[5] = h[5] &+ f; h[6] = h[6] &+ g; h[7] = h[7] &+ hh
            chunk += 64
        }
        var out: [UInt8] = []
        out.reserveCapacity(32)
        for value in h {
            out.append(UInt8((value >> 24) & 0xff))
            out.append(UInt8((value >> 16) & 0xff))
            out.append(UInt8((value >> 8) & 0xff))
            out.append(UInt8(value & 0xff))
        }
        return out
    }

    // MARK: - 官方 AlgorithmUtil 复现

    /// generateDF(String)：反转字符串 → SHA-256(UTF-8) → SHA-256(字节) → 取前 4 字节。
    static func generateDF(suffix: String) -> [UInt8] {
        let first = sha256(Array(suffix.utf8.reversed()))
        let second = sha256(first)
        return Array(second.prefix(4))
    }

    /// xorByteArray：输出长度等于第一个数组；第二个数组按 i % count 循环（官方 a(this.F) 与 DF 均 4 字节）。
    static func xorByteArray(_ first: [UInt8], _ second: [UInt8]) -> [UInt8] {
        guard !first.isEmpty, !second.isEmpty else { return [] }
        var out = [UInt8](repeating: 0, count: first.count)
        for i in 0..<first.count { out[i] = first[i] ^ second[i % second.count] }
        return out
    }

    /// generatePairCode([B, [B)：xor → 取 [1..<4] 三字节 → 6 位十六进制 → parseInt(16) → % 1_000_000 → 小于 100000 则加 100000。
    static func generatePairCode(rnd: [UInt8], df: [UInt8]) -> Int? {
        guard rnd.count == 4, df.count == 4 else { return nil }
        let xored = xorByteArray(rnd, df)
        let part = Array(xored[1..<4])
        let hex = part.map { String(format: "%02X", $0) }.joined()
        guard let raw = Int(hex, radix: 16) else { return nil }
        var code = raw % 1_000_000
        if code < 100_000 { code += 100_000 }
        return code
    }

    /// 官方 DigitalKeyService.a(ScanResult)：从 AD type 0xFF（manufacturerData）取 5 字节 payload 的前 4 字节作为车端随机数。
    static func broadcastRandom(manufacturerData: Data?) -> [UInt8]? {
        guard let data = manufacturerData else { return nil }
        let bytes = [UInt8](data)
        // CoreBluetooth 的 CBAdvertisementDataManufacturerDataKey：2 字节 Company ID + 3 字节数据，共 5 字节。
        if bytes.count == 5 { return Array(bytes.prefix(4)) }
        // 兜底：若传入完整 AD 结构 [len=0x06][0xFF][5 字节 payload]，也按官方解析接受。
        if bytes.count == 7, bytes[0] == 6, bytes[1] == 0xFF { return Array(bytes[2..<6]) }
        return nil
    }

    /// VIN（17 位取后 12 位；或已是 12 位后缀）+ 当前车广播 manufacturerData → 6 位配对码。
    static func pairingCode(vin: String, manufacturerData: Data?) -> Int? {
        let suffix: String
        if vin.count == 17 { suffix = String(vin.suffix(12)) }
        else if vin.count == 12 { suffix = vin }
        else { return nil }
        guard let rnd = broadcastRandom(manufacturerData: manufacturerData) else { return nil }
        return generatePairCode(rnd: rnd, df: generateDF(suffix: suffix))
    }

    /// 仅用于屏幕显示（6 位数字字符串，保留前导位即使算法结果恒为 6 位）。
    static func displayText(_ code: Int) -> String {
        String(format: "%06d", code)
    }
}
