import Foundation
import CoreBluetooth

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


    weak var keyProvider: IccdSessionKeyProvider?
    var onLog: (String) -> Void
    var onFrame: ((UInt8, UInt8, Data) -> Void)?

    private var timeout: Timer?
    private var ready = false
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

    func connect(to candidate: CBPeripheral) {
        guard central.state == .poweredOn else { return onLog("连接端蓝牙未就绪") }
        guard peripheral == nil else { return onLog("已有连接或正在连接，请先断开") }
        // CBPeripheral 必须由发起连接的 central 获取。
        guard let p = central.retrievePeripherals(withIdentifiers: [candidate.identifier]).first else {
            return onLog("设备已不可用，请重新扫描")
        }
        peripheral = p
        p.delegate = self
        onLog("正在连接，等待服务和通知订阅")
        timeout = Timer.scheduledTimer(withTimeInterval: 20, repeats: false) { [weak self] _ in
            self?.fail("连接或订阅超时")
        }
        central.connect(p, options: nil)
    }

    func disconnect() {
        let p = peripheral
        clear()
        if let p, central.state == .poweredOn { central.cancelPeripheralConnection(p) }
    }

    private lazy var rke = RKEFlow(log: { [weak self] in self?.onLog($0) })

    func startRKE(_ action: IccdCommands.RKEAction?, authenticationRandom: Data) {
        rke.start(action, authenticationRandom: authenticationRandom) { [weak self] command in
            guard let self else { throw IccdError.notConnected }
            try self.send(msgId: command.msgId, cmdId: command.cmdId, tlv: command.tlv,
                          encrypted: command.encrypted, isRequest: command.isRequest)
        }
    }

    private func deliver(_ flags: UInt8, _ seq: UInt8, _ payload: Data) {
        let consumed = rke.handle(flags: flags, payload: payload) { data in
            guard let key = keyProvider?.k2, let iv = keyProvider?.iv else { return nil }
            return try? CryptoUtils.aesCBCCryptICCE(data, key: key, iv: iv, encrypt: false)
        }
        if consumed { return }
        onFrame?(flags, seq, payload)
    }

    private func clear() {
        rke.reset()
        timeout?.invalidate()
        timeout = nil
        peripheral?.delegate = nil
        peripheral = nil
        writeChar = nil
        notifyChar = nil
        ready = false
        reassembly.removeAll()
        expectedSeq = 1
    }

    private func fail(_ message: String) {
        onLog(message)
        disconnect()
    }

    /// 发送一条 ICCE 命令；encrypted=true 时用会话密钥 AES-128-CBC 加密
    func send(msgId: UInt8, cmdId: UInt8, tlv: Data,
              encrypted: Bool = false, isRequest: Bool = false, isAsync: Bool = false) throws {
        guard ready, let writeChar, let peripheral, peripheral.state == .connected else {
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
        if central.state != .poweredOn { clear() }
        onLog("ICCE 蓝牙状态: \(central.state.rawValue)")
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String : Any]) {
        onLog("系统恢复蓝牙管理器，需重新确认连接")
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard self.peripheral === peripheral else { return }
        onLog("已连接，开始发现服务")
        peripheral.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard self.peripheral === peripheral else { return }
        clear()
        onLog("连接失败，错误码 \((error as NSError?)?.code ?? -1)")
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard self.peripheral === peripheral else { return }
        clear()
        onLog("蓝牙已断开，错误码 \((error as NSError?)?.code ?? 0)")
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard self.peripheral === peripheral else { return }
        guard error == nil, let service = peripheral.services?.first(where: { $0.uuid == Self.serviceUUID }) else {
            return fail("未发现目标服务或服务发现失败")
        }
        peripheral.discoverCharacteristics([Self.writeUUID, Self.notifyUUID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard self.peripheral === peripheral else { return }
        guard error == nil, let chars = service.characteristics,
              let write = chars.first(where: { $0.uuid == Self.writeUUID }),
              let notify = chars.first(where: { $0.uuid == Self.notifyUUID }),
              notify.properties.contains(.notify) || notify.properties.contains(.indicate) else {
            return fail("未找到所需特征或不支持通知")
        }
        writeChar = write.properties.contains(.write) ? write : nil
        notifyChar = notify
        peripheral.setNotifyValue(true, for: notify)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard self.peripheral === peripheral, characteristic === notifyChar else { return }
        guard error == nil, characteristic.isNotifying else { return fail("通知订阅失败或中断") }
        timeout?.invalidate()
        timeout = nil
        ready = writeChar != nil
        onLog(ready ? "GATT 就绪，通知已订阅（未认证）" : "已订阅，仅接收，不支持带响应写入")
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard self.peripheral === peripheral, characteristic === notifyChar,
              error == nil, let data = characteristic.value else { return }
        guard let parsed = IccdFramer.parse(data) else {
            onLog("帧 CRC 校验失败或格式不符，忽略 \(data.count) 字节")
            return
        }
        let (flags, seq, payload) = parsed
        if (flags & IccdFramer.Flags.multi) == 0 {
            deliver(flags, seq, payload)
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
            deliver(flags, 0, complete)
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
