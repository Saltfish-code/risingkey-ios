import Foundation

/// ICCE 数字钥匙的帧格式与命令构造，按 reverse/d_b_Parser.java、CommandCenter、Constants、CrcUtils 复刻。
/// 线上帧（官方 d.b.Parser）：
///   [0]=0x5A | [1..2]=len 大端 (len = 总长-5 = 载荷区+2) | [3]=flags | [4]=seq |
///   [5]=msgId | [6]=cmdId | [7..<total-2]=载荷(APDU) | 末 2 字节=CRC16-CCITT-FALSE(大端，覆盖前面全部字节)
///   flags: bit0=multi(首片或末片) bit1=more(中间片或末片) bit2=async bit3=encrypted bit4=isRequest
///   分片：首片 bit0=1,bit1=0（[5]=msgId [6]=cmdId，载荷从 7 开始）；中间片 bit0=0,bit1=1（载荷从 5 开始）；
///        末片 bit0=1,bit1=1（载荷从 5 开始）。与 d_b_Parser.java:312-373 一致。
enum IccdFramer {

    static let marker: UInt8 = 0x5A
    static let chunkSize = 144   // MTU_SIZE 160 * 0.9

    enum Flags {
        static let multi: UInt8   = 0x01   // bit0
        static let more: UInt8    = 0x02   // bit1
        static let async: UInt8   = 0x04
        static let encrypted: UInt8 = 0x08
        static let isRequest: UInt8 = 0x10
    }

    private static var fragMsgId: UInt8 = 0
    private static var fragCmdId: UInt8 = 0
    private static var fragPayload = Data()
    private static var fragActive = false
    /// 最近一次 parse 返回 nil 时：是否只是有效分片已缓存、等待后续分片。
    private(set) static var lastParseBuffered = false

    /// 断开/重连时清空未完成的分片重组缓冲。
    static func reset() {
        fragActive = false
        fragPayload = Data()
        fragMsgId = 0
        fragCmdId = 0
        lastParseBuffered = false
    }

    static func crc16CCITTFalse<S: Sequence>(_ data: S) -> UInt16 where S.Element == UInt8 {
        var crc: UInt16 = 0xFFFF
        for byte in data {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 {
                if (crc & 0x8000) != 0 {
                    crc = (crc << 1) ^ 0x1021
                } else {
                    crc <<= 1
                }
            }
        }
        return crc
    }

    /// 单帧：payload 为 [msgId, cmdId] + APDU（加密时已是密文），与官方 d.b.a(BleRequestBody) 单帧布局一致。
    private static func frame(flags: UInt8, seq: UInt8, payload: Data) -> Data {
        let len = payload.count + 2
        var out = Data([marker, UInt8((len >> 8) & 0xFF), UInt8(len & 0xFF), flags, seq])
        out.append(payload)
        let crc = crc16CCITTFalse(out)
        out.append(UInt8((crc >> 8) & 0xFF))
        out.append(UInt8(crc & 0xFF))
        return out
    }

    /// 打包：payload 已经包含 [msgId, cmdId] 前缀（由调用方拼好，必要时加密）。
    static func frames(msgId: UInt8, cmdId: UInt8, payload: Data,
                       encrypted: Bool, isRequest: Bool, isAsync: Bool) -> [Data] {
        var base: UInt8 = 0
        if encrypted { base |= Flags.encrypted }
        if isRequest { base |= Flags.isRequest }
        if isAsync { base |= Flags.async }

        if payload.count <= chunkSize {
            return [frame(flags: base, seq: 0, payload: payload)]
        }

        var out: [Data] = []
        var offset = 0
        var seq: UInt8 = 0
        while offset < payload.count {
            let take = min(chunkSize, payload.count - offset)
            let slice = Data(payload[offset..<(offset + take)])
            let isFirst = (seq == 0)
            let isLast = (offset + take >= payload.count)
            var f = base
            if isFirst {
                f |= Flags.multi                       // bit0=1, bit1=0
            } else if isLast {
                f |= Flags.multi | Flags.more          // bit0=1, bit1=1
            } else {
                f |= Flags.more                        // bit0=0, bit1=1
            }
            out.append(frame(flags: f, seq: seq, payload: slice))
            offset += take
            seq += 1
        }
        return out
    }

    /// 解析收到的 BLE 通知（含分片重组），返回 CRC 校验通过的完整帧。
    /// 返回的 payload 统一为 [msgId, cmdId] + 原始载荷区（明文为 APDU 或外层 TLV；加密单帧为密文）。
    static func parse(_ raw: Data) -> (flags: UInt8, seq: UInt8, payload: Data)? {
        lastParseBuffered = false
        guard raw.count >= 7, raw[0] == marker else { return nil }
        let len = (Int(raw[1]) << 8) | Int(raw[2])
        guard len >= 4, len + 5 == raw.count else { return nil }
        let flags = raw[3]
        let seq = raw[4]
        let end = raw.count - 2
        let expected = (UInt16(raw[end]) << 8) | UInt16(raw[end + 1])
        guard crc16CCITTFalse(raw[0..<end]) == expected else { return nil }

        let encrypted = (flags & Flags.encrypted) != 0
        let bit0 = (flags & Flags.multi) != 0
        let bit1 = (flags & Flags.more) != 0

        if !bit0 && !bit1 {
            // 单帧：载荷区从 5 开始。必须返回从 0 开始的新 Data（Data 切片会保留原下标，
            // 上层 handleIccdFrame 直接访问 payload[0]/payload[1] 会越界崩溃）。
            reset()
            guard raw.count >= 9 else { return nil }
            return (flags, seq, Data(raw[5..<end]))
        }

        // 分片只在未加密路径支持（认证握手阶段）。
        if encrypted { return nil }

        if bit0 && !bit1 {
            // 首片：[5]=msgId [6]=cmdId，正文从 7 开始。
            guard raw.count >= 9 else { return nil }
            fragMsgId = raw[5]
            fragCmdId = raw[6]
            fragPayload = Data(raw[7..<end])   // 重新基于 0 的 Data
            fragActive = true
            lastParseBuffered = true
            return nil
        }
        if !bit0 && bit1 {
            // 中间片：正文从 5 开始。
            guard fragActive else { return nil }
            fragPayload.append(Data(raw[5..<end]))
            lastParseBuffered = true
            return nil
        }
        // 末片：正文从 5 开始，拼接后输出完整帧（新 Data，下标从 0 开始）。
        guard fragActive else { return nil }
        fragPayload.append(Data(raw[5..<end]))
        let payload = Data([fragMsgId, fragCmdId]) + fragPayload
        reset()
        return (flags, seq, payload)
    }

    /// 解析失败时只输出帧头（5 字节：标记、长度高/低、flags、seq），不含原始载荷。
    /// E16：不足 5 字节不输出（避免把 1 字节短数据原样当成“帧头”打印）。
    static func headerHex(_ raw: Data) -> String {
        guard raw.count >= 5 else { return "" }
        return raw.prefix(5).map { String(format: "%02x", $0) }.joined()
    }

    /// 官方 d.b.d：车载通知载荷外层为 [type][len][value]，取首个 value；不是合法包裹返回 nil。
    static func unwrapOuterTLV(_ data: Data) -> Data? {
        guard data.count >= 2 else { return nil }
        let len = Int(data[1])
        guard len > 0, data.count >= 2 + len else { return nil }
        return Data(data[2..<(2 + len)])
    }

    /// TLV：tag(1) + len(1) + value
    static func tlv(tag: UInt8, value: Data) -> Data {
        Data([tag, UInt8(value.count)]) + value
    }

    static func tlv(tag: UInt8, hex: String) -> Data {
        let v = Data(hexStr: hex) ?? Data()
        return tlv(tag: tag, value: v)
    }

    /// 0.80：按 Data 的 startIndex/endIndex 遍历并把 value 重新包装为 0 起始的 Data，
    /// 避免对 Data 切片（如外层 parseTLV 返回的 value 或 dropFirst 结果）再次解析时下标越界崩溃。
    static func parseTLV(_ data: Data) -> [(tag: UInt8, value: Data)] {
        var out: [(UInt8, Data)] = []
        var i = data.startIndex
        while i + 2 <= data.endIndex {
            let len = Int(data[i + 1])
            let valueStart = i + 2
            let valueEnd = valueStart + len
            guard valueEnd <= data.endIndex else { break }
            out.append((data[i], Data(data[valueStart..<valueEnd])))
            i = valueEnd
        }
        return out
    }
}

extension Data {
    init?(hexStr: String) {
        let s = hexStr.replacingOccurrences(of: " ", with: "")
        guard s.count % 2 == 0 else { return nil }
        var bytes: [UInt8] = []
        var idx = s.startIndex
        while idx < s.endIndex {
            let next = s.index(idx, offsetBy: 2)
            guard let b = UInt8(s[idx..<next], radix: 16) else { return nil }
            bytes.append(b)
            idx = next
        }
        self = Data(bytes)
    }
    var hexString: String { map { String(format: "%02x", $0) }.joined() }
}
