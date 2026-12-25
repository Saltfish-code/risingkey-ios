import Foundation
import CoreBluetooth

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

/// ICCE 会话密钥来源（由白盒层 / 握手过程填充）。
protocol IccdSessionKeyProvider: AnyObject {
    var k2: Data? { get }
    var iv: Data? { get }
}

/// 连接 GATT FFE0，写 FFFD，订阅 FFFE；按 ICCE 帧格式收发。
final class IccdBleClient: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {

    static let serviceUUID = CBUUID(string: "0000FFE0-0000-1000-8000-00805F9B34FB")
    static let writeUUID = CBUUID(string: "0000FFFD-0000-1000-8000-00805f9b34fb")
    static let notifyUUID = CBUUID(string: "0000fffe-0000-1000-8000-00805f9b34fb")
    static let cccdUUID = CBUUID(string: "00002902-0000-1000-8000-00805f9b34fb")

    weak var keyProvider: IccdSessionKeyProvider?
    var onLog: (String) -> Void
    var onFrame: ((UInt8, UInt8, Data) -> Void)?

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeChar: CBCharacteristic?
    private var notifyChar: CBCharacteristic?
    private var reassembly = Data()
    private var expectedSeq = 1

    init(onLog: @escaping (String) -> Void) {
        self.onLog = onLog
        super.init()
        central = CBCentralManager(delegate: self, queue: .main,
                                   options: [CBCentralManagerOptionRestoreIdentifierKey: "risingkey.icce"])
    }

    func connect(to peripheral: CBPeripheral) {
        self.peripheral = peripheral
        peripheral.delegate = self
        central.connect(peripheral, options: nil)
    }

    func disconnect() {
        if let p = peripheral { central.cancelPeripheralConnection(p) }
        peripheral = nil
        writeChar = nil
        notifyChar = nil
    }

    /// 发送一条 ICCE 命令；encrypted=true 时用会话密钥 AES-128-CBC 加密
    func send(msgId: UInt8, cmdId: UInt8, tlv: Data,
              encrypted: Bool = false, isRequest: Bool = false, isAsync: Bool = false) throws {
        guard let writeChar = writeChar, let peripheral = peripheral else {
            throw IccdError.notConnected
        }
        var body = Data([msgId, cmdId]) + tlv
        if encrypted {
            guard let k2 = keyProvider?.k2, let iv = keyProvider?.iv else {
                throw IccdError.noSessionKey
            }
            body = try CryptoUtils.aesCBCCryptICCE(body, key: k2, iv: iv, encrypt: true)
        }
        let frames = IccdFramer.frames(msgId: msgId, cmdId: cmdId, payload: body,
                                       encrypted: encrypted, isRequest: isRequest, isAsync: isAsync)
        for f in frames {
            peripheral.writeValue(f, for: writeChar, type: .withResponse)
        }
        onLog("发送 \(frames.count) 帧 msgId=\(msgId) cmdId=\(cmdId) enc=\(encrypted)")
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        onLog("ICCE 蓝牙状态: \(central.state.rawValue)")
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String : Any]) {
        onLog("ICCE 会话已恢复")
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        onLog("已连接 \(peripheral.name ?? "车辆")，开始发现服务")
        peripheral.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        onLog("连接失败: \(error?.localizedDescription ?? "未知")")
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for s in services where s.uuid == Self.serviceUUID {
            peripheral.discoverCharacteristics([Self.writeUUID, Self.notifyUUID], for: s)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let chars = service.characteristics else { return }
        for c in chars {
            if c.uuid == Self.writeUUID { writeChar = c }
            if c.uuid == Self.notifyUUID {
                notifyChar = c
                peripheral.setNotifyValue(true, for: c)
                if let cccd = c.descriptors?.first(where: { $0.uuid == Self.cccdUUID }) {
                    peripheral.writeValue(Data([0x01, 0x00]), for: cccd, type: .withResponse)
                }
            }
        }
        peripheral.requestMtu(185)
        onLog("GATT 就绪 write=\(writeChar != nil) notify=\(notifyChar != nil)")
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value else { return }
        guard let parsed = IccdFramer.parse(data) else {
            onLog("帧 CRC 校验失败或格式不符，忽略 \(data.count) 字节")
            return
        }
        let (flags, seq, payload) = parsed
        if (flags & IccdFramer.Flags.multi) == 0 {
            onFrame?(flags, seq, payload)
            return
        }
        if seq == 0 {
            reassembly = payload
            expectedSeq = 1
        } else if seq == expectedSeq {
            reassembly.append(payload)
            expectedSeq += 1
        } else {
            onLog("分片序号异常: 期望 \(expectedSeq) 收到 \(seq)")
            reassembly.removeAll()
            return
        }
        if (flags & IccdFramer.Flags.more) == 0 {
            let complete = reassembly
            reassembly.removeAll()
            onFrame?(flags, 0, complete)
        }
    }
}

enum IccdError: LocalizedError {
    case notConnected
    case noSessionKey
    var errorDescription: String? {
        switch self {
        case .notConnected: return "尚未连接车辆 GATT 服务"
        case .noSessionKey: return "尚无会话密钥 k2/iv（需先完成白盒初始化与 BLE 认证握手）"
        }
    }
}
