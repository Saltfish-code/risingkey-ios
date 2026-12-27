import Foundation

/// ICCE 数字钥匙的帧格式与命令构造，按 classes38.dex 的 d.b(Parser)、
/// com.uaes.key.core.CommandCenter、Constants 与 CrcUtils 复刻。
enum IccdFramer {

    static let marker: UInt8 = 0x5A
    static let chunkSize = 144   // MTU_SIZE 160 * 0.9

    enum Flags {
        static let multi: UInt8   = 0x01
        static let more: UInt8    = 0x02
        static let async: UInt8   = 0x04
        static let encrypted: UInt8 = 0x08
        static let isRequest: UInt8 = 0x10
    }

    static func crc16CCITTFalse(_ data: Data) -> UInt16 {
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

    /// 单帧或多帧打包。payload 已含 [msgId, cmdId] + TLV 数据（必要时已加密）。
    static func frames(msgId: UInt8, cmdId: UInt8, payload: Data,
                       encrypted: Bool, isRequest: Bool, isAsync: Bool) -> [Data] {
        var flags: UInt8 = 0
        if encrypted { flags |= Flags.encrypted }
        if isRequest { flags |= Flags.isRequest }
        if isAsync { flags |= Flags.async }

        if payload.count + 2 <= chunkSize {
            return [frame(marker: msgId, flags: flags, seq: 0, body: payload)]
        }

        var out: [Data] = []
        var offset = 0
        var seq = 0
        while offset < payload.count {
            let take = min(chunkSize, payload.count - offset)
            let slice = payload[offset..<(offset + take)]
            let isFirst = (seq == 0)
            let isLast = (offset + take >= payload.count)
            var f = flags
            if isFirst {
                // 首帧标识 0x5A，seq=0，帧头后带 msgId/cmdId
                let body = Data([msgId, cmdId]) + slice
                f |= Flags.multi
                if !isLast { f |= Flags.more }
                out.append(frame(marker: IccdFramer.marker, flags: f, seq: UInt8(seq), body: body))
            } else if isLast {
                f |= Flags.multi
                out.append(frame(marker: msgId, flags: f, seq: UInt8(seq), body: slice))
            } else {
                f |= Flags.multi | Flags.more
                out.append(frame(marker: IccdFramer.marker, flags: f, seq: UInt8(seq), body: slice))
            }
            offset += take
            seq += 1
        }
        return out
    }

    private static func frame(marker: UInt8, flags: UInt8, seq: UInt8, body: Data) -> Data {
        let len = UInt16(body.count + 2)
        var head = Data([marker, UInt8(len & 0xFF), UInt8(len >> 8), flags, seq])
        let crc = crc16CCITTFalse(head + body)
        head.append(UInt8(crc >> 8))
        head.append(UInt8(crc & 0xFF))
        return head + body
    }

    /// 解析收到的 BLE 通知帧，返回 CRC 校验通过的 (flags, seq, payload)
    static func parse(_ raw: Data) -> (flags: UInt8, seq: UInt8, payload: Data)? {
        guard raw.count >= 9, raw[0] == marker else { return nil }
        let len = Int(raw[1]) | (Int(raw[2]) << 8)
        guard len + 5 == raw.count else { return nil }
        let flags = raw[3]
        let seq = raw[4]
        let body = raw[7..<(raw.count - 2)]
        let expectedCRC = (UInt16(raw[raw.count - 2]) << 8) | UInt16(raw[raw.count - 1])
        let head = raw[0..<5]
        guard crc16CCITTFalse(head + body) == expectedCRC else { return nil }
        return (flags, seq, Data(body))
    }

    /// TLV：tag(1) + len(1) + value
    static func tlv(tag: UInt8, value: Data) -> Data {
        Data([tag, UInt8(value.count)]) + value
    }

    static func tlv(tag: UInt8, hex: String) -> Data {
        let v = Data(hexStr: hex) ?? Data()
        return tlv(tag: tag, value: v)
    }

    static func parseTLV(_ data: Data) -> [(tag: UInt8, value: Data)] {
        var out: [(UInt8, Data)] = []
        var i = 0
        while i + 2 <= data.count {
            let len = Int(data[i + 1])
            guard i + 2 + len <= data.count else { break }
            out.append((data[i], data[(i + 2)..<(i + 2 + len)]))
            i += 2 + len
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
