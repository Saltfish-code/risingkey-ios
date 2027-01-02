import Foundation
import CoreBluetooth

/// ICCE 会话密钥来源（由白盒层 / 握手过程填充）。
protocol IccdSessionKeyProvider: AnyObject {
    var k2: Data? { get }
    var iv: Data? { get }
}

/// 连接 GATT FFE0，写 FFFD，订阅 FFE1/FFFE；按 ICCE 帧格式收发。
final class IccdBleClient: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate, CBPeripheralManagerDelegate {

    static let serviceUUID = CBUUID(string: "0000FFE0-0000-1000-8000-00805F9B34FB")
    static let writeUUID = CBUUID(string: "0000FFFD-0000-1000-8000-00805f9b34fb")
    static let notifyUUID = CBUUID(string: "0000ffe1-0000-1000-8000-00805F9B34FB")


    weak var keyProvider: IccdSessionKeyProvider?
    var onLog: (String) -> Void
    var onFrame: ((UInt8, UInt8, Data) -> Void)?
    var onLinkChange: ((Bool) -> Void)?
    /// 异步失败：阶段、系统错误域（可为 nil=无错误）、系统错误码（可为 nil=无码）。
    var onFailure: ((_ phase: String, _ domain: String?, _ code: Int?) -> Void)?
    /// E10：固定枚举的进度里程碑与当前等待步骤（不含设备标识/报文/自由文本）。
    var onProgress: ((_ milestone: String?, _ waiting: String?) -> Void)?
    /// E16：通知回调脱敏聚合诊断（来源/订阅状态/时间/长度类别/解析类别/计数/错误域码；不含内容、帧头、设备标识、随机数或 PIN）。
    var onNotifyDiag: ((NotifyDiagEvent, String?) -> Void)?
    /// E16：当前轮令牌（模型在发起连接时设置），用于换轮/迟到隔离。
    var notifyRoundToken: String?
    /// E18：FFE1 收到 1 字节 0x20 时通知模型刷新本机配对码显示（仅协议触发，不记录字节内容）。
    var onPairingCodeHint: (() -> Void)?
    /// 0.64 临时全量原始诊断：记录所有收到的通知与发出的帧十六进制（仅本机文件，不进安全摘要）。
    var onRawDiag: ((String) -> Void)?
    /// 0.71：受控 RKE 流程事件（固定枚举，不含随机数/密文）。
    var onRKE: ((RKEFlow.Event) -> Void)?
    /// 0.73：车端测距广播状态（started/failed/stopped；仅固定 token）。
    var onRangingAdvertise: ((String) -> Void)?
    /// 0.87：已连接状态下的 readRSSI 回调（用于锁屏后台不依赖广播扫描的走远→返回判定）。
    var onConnectionRSSI: ((Int) -> Void)?
    /// 0.95（E34）：系统状态恢复回调（只回传外设 UUID 列表供上层做已知车辆匹配，不写日志）。
    var onRestoreState: (([UUID]) -> Void)?
    /// 0.97 后续（E50）：连接阶段变化回调，区分本地排队与真正提交到 CoreBluetooth。
    var onConnectStage: ((ConnectionAttemptStage) -> Void)?
    private(set) var connectStage: ConnectionAttemptStage = .idle
    private var activeAttemptGeneration: UInt64?

    private func notifySource(_ characteristic: CBCharacteristic) -> String {
        characteristic.uuid == Self.notifyUUID ? "FFE1" : "其他来源"
    }

    private func setConnectStage(_ stage: ConnectionAttemptStage) {
        guard connectStage != stage else { return }
        connectStage = stage
        onConnectStage?(stage)
    }

    private var timeout: Timer?
    /// 0.93（E26）：挂起连接等待车辆可无超时，但系统已连上后的服务发现/订阅初始化必须有独立超时。
    private static let gattInitTimeout: TimeInterval = 20.0
    private var ready = false
    private var readiness = LinkReadiness()
    private var connecting = false
    /// 0.95（E37）：当前连接尝试是否已经收到 didConnect；未收到前的迟到断开视为旧连接取消回调。
    private var linkAttempt = LinkAttemptTracker()
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeChar: CBCharacteristic?
    private var notifyChars: [CBCharacteristic] = []
    // 0.73：车端测距广播（peripheral 角色；官方 02/01 后启动 FFFD + 设备名广播）
    private var rangingManager: CBPeripheralManager?
    private var rangingWanted = false
    private var rangingAdvertising = false
    private var rangingLocalName = ""
    private var lastRawRssiAt = Date.distantPast
    private var pendingServices = 0
    private var subscribing = false
    // 0.82：无感循环自动重连时，等待系统真正断开旧连接后再发起新连接。
    private var cancelCompletion: ((Bool) -> Void)?
    // 0.98（E66）：恢复、重连、主动取消共用同一按外设管理的取消流程，每个待取消外设独立计时与有界重试。
    private var cancelTimers: [UUID: Timer] = [:]
    // 0.97（E41/E44）：旧连接取消回调未回来、或 CBCentralManager 尚未 poweredOn 时先排队连接，避免异步时序误伤。
    private var queuedConnect: (peripheralID: UUID, timeout: TimeInterval?)?
    private var queuedConnectFallback: Timer?
    // 0.98（E55）：按外设串行管理取消标记；超时先核对系统状态，不直接移除标记抢跑新连接。
    static let cancelUnresolvedCooldown: TimeInterval = 1.5
    private var cancelUnresolvedAt: [UUID: TimeInterval] = [:]
    private var cancelGate = PeripheralCancelGate()
    private var cancelPendingID: UUID?
    private var cancelUnresolvedLogged = false
    // 0.83 (94)：断开前先发 03/01 APP_BLE_DISCONNECT(03)，延迟 0.15 秒再真正断开。
    private var pendingAppDisconnectGeneration = 0
    // 0.87：连接 RSSI 与最近一次连接过的外设标识（仅内存/由上层持久化 UUID，不写日志）。
    private var rssiRequestPending = false
    private(set) var lastPeripheralID: UUID?

    var peripheralIdentifier: UUID? { peripheral?.identifier ?? lastPeripheralID }

    enum Link: String {
        case starting = "准备中", scanning = "扫描中", connecting = "连接中"
        case connected = "已连接", disconnected = "未连接"
    }

    private var scanTarget: UUID?
    private let report: ((Link, String) -> Void)?

    // Home attempts are foreground, user-initiated and never restored.
    init(onLog: @escaping (String) -> Void, target: UUID? = nil,
         report: ((Link, String) -> Void)? = nil) {
        self.scanTarget = target
        self.report = report
        self.onLog = onLog
        super.init()
        central = CBCentralManager(delegate: self, queue: .main,
                                   options: target == nil ? [CBCentralManagerOptionRestoreIdentifierKey: "risingkey.icce"] : nil)
        if target != nil {
            timeout = Timer.scheduledTimer(withTimeInterval: 15, repeats: false) { [weak self] _ in
                self?.fail("未发现目标，请靠近车辆后重试")
            }
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard peripheral.identifier == scanTarget else { return }
        central.stopScan()
        scanTarget = nil
        timeout?.invalidate()
        report?(.connecting, "正在检查钥匙服务")
        connect(to: peripheral)
    }

    @discardableResult
    func connect(to candidate: CBPeripheral, timeout: TimeInterval? = 20) -> Bool {
        connect(peripheralID: candidate.identifier, timeout: timeout)
    }

    /// 0.87：按系统保存的外设 UUID 发起连接/挂起重连（不需要扫描）；timeout=nil 时依赖 CoreBluetooth 的挂起连接，
    /// 在锁屏后台由系统在车辆广播出现时完成连接。
    @discardableResult
    func connect(peripheralID: UUID, timeout: TimeInterval? = 20) -> Bool {
        guard peripheral == nil else {
            onLog("已有连接或正在连接，请先断开")
            return false
        }
        switch central.state {
        case .poweredOn:
            break
        case .unknown, .resetting:
            // 0.97（E44）：CBCentralManager 初始化是异步的；蓝牙尚未就绪时先排队等待，不误记为连接失败。
            queuedConnect = (peripheralID: peripheralID, timeout: timeout)
            scheduleQueuedConnectFallback()
            setConnectStage(.waitingBluetooth)
            onLog("等待蓝牙管理器就绪后连接")
            onProgress?("等待系统蓝牙就绪", "等待连接回调")
            return true
        default:
            onLog("连接端蓝牙未就绪")
            onFailure?("蓝牙状态", nil, nil)
            return false
        }
        if cancelGate.isPending(peripheralID) {
            // 0.97（E41）：旧连接取消回调还没回来前先排队，避免同一 CBPeripheral 对象上的旧回调误伤新连接。
            queuedConnect = (peripheralID: peripheralID, timeout: timeout)
            scheduleQueuedConnectFallback()
            setConnectStage(.waitingCancel)
            onLog("等待旧连接取消回调后再连接")
            onProgress?("等待旧连接取消完成", "等待连接回调")
            return true
        }
        if cancelGate.isUnresolved(peripheralID) {
            // 0.98（E66 复查）：取消结果未确认不能当成功；只有系统状态明确 disconnected 才是新的有效证据。
            // 0.98 热修：CoreBluetooth 恢复外设可能长期停在 disconnecting 且无回调；冷却后释放未确认限制，按新连接尝试重试。
            if let p = central.retrievePeripherals(withIdentifiers: [peripheralID]).first, p.state == .disconnected {
                if cancelGate.confirmUnresolvedDisconnected(peripheralID) {
                    cancelUnresolvedAt.removeValue(forKey: peripheralID)
                    onRawDiag?("CANCEL unresolved cleared by state=disconnected")
                }
            } else if let since = cancelUnresolvedAt[peripheralID],
                      MonotonicClock.now() - since >= Self.cancelUnresolvedCooldown {
                let p = central.retrievePeripherals(withIdentifiers: [peripheralID]).first
                if cancelGate.releaseUnresolvedForRetry(peripheralID) {
                    cancelUnresolvedAt.removeValue(forKey: peripheralID)
                    if p == nil {
                        onRawDiag?("CANCEL unresolved released without peripheral")
                    } else {
                        onRawDiag?("CANCEL unresolved released for retry state=\(p?.state.rawValue ?? -1)")
                    }
                    onLog("旧连接取消未确认已冷却，按新尝试重新连接")
                }
            } else {
                onRawDiag?("CONNECT blocked cancelUnresolved")
                onLog("旧连接取消结果未确认，系统仍未确认断开，暂不发起新连接；等待系统状态恢复")
                return false
            }
        }
        // CBPeripheral 必须由发起连接的 central 获取。
        guard let p = central.retrievePeripherals(withIdentifiers: [peripheralID]).first else {
            fail("设备已不可用，请重新扫描", phase: "设备不可用")
            return false
        }
        pendingAppDisconnectGeneration += 1
        activeAttemptGeneration = linkAttempt.beginConnect()
        setConnectStage(.waitingSystem)
        peripheral = p
        lastPeripheralID = peripheralID
        connecting = true
        readiness.beginConnect()
        p.delegate = self
        onLog("正在连接，等待服务和通知订阅")
        onProgress?("连接请求已发出", "等待连接回调")
        self.timeout?.invalidate()
        if let timeout {
            self.timeout = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
                self?.fail("连接或订阅超时", phase: "超时")
            }
        } else {
            self.timeout = nil
            onProgress?("等待车辆蓝牙进入范围", "挂起连接（无超时）")
        }
        central.connect(p, options: nil)
        return true
    }

    private func scheduleQueuedConnectFallback() {
        queuedConnectFallback?.invalidate()
        queuedConnectFallback = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
            self?.forceFlushQueuedConnect()
        }
    }

    private func forceFlushQueuedConnect() {
        guard let queued = queuedConnect else { return }
        // 0.98（E55）：兜底超时不再移除取消标记或绕过蓝牙状态；取消未闭环就继续排队，等真实回调/状态检查。
        guard central.state == .poweredOn else {
            onRawDiag?("QUEUED connect still waiting bluetooth state=\(central.state.rawValue)")
            return
        }
        guard !cancelGate.isBlocked(queued.peripheralID) else {
            onRawDiag?("QUEUED connect still waiting cancel")
            return
        }
        flushQueuedConnectIfPossible()
    }

    private func flushQueuedConnectIfPossible() {
        guard let queued = queuedConnect, central.state == .poweredOn,
              !cancelGate.isBlocked(queued.peripheralID) else { return }
        queuedConnect = nil
        queuedConnectFallback?.invalidate()
        queuedConnectFallback = nil
        _ = connect(peripheralID: queued.peripheralID, timeout: queued.timeout)
    }

    /// 0.87：仅由上层在已认证连接活跃时调用；返回结果走 onConnectionRSSI。
    func requestConnectionRSSI() {
        guard ready, !rssiRequestPending, let p = peripheral, p.state == .connected else { return }
        rssiRequestPending = true
        p.readRSSI()
    }

    func disconnect(notifyingVehicle: Bool = false) {
        if notifyingVehicle, sendAppBleDisconnectIfPossible() {
            pendingAppDisconnectGeneration += 1
            let generation = pendingAppDisconnectGeneration
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                guard let self, self.pendingAppDisconnectGeneration == generation else { return }
                self.disconnect()
            }
            return
        }
        let p = peripheral
        let hadQueued = queuedConnect != nil
        // 0.98（E67）：同一外设重复调用 disconnect 必须幂等；没有可断开的本地状态时保留第一次取消的标记和计时器。
        guard p != nil || hadQueued || connecting || ready || cancelCompletion != nil || cancelPendingID != nil else { return }
        pendingAppDisconnectGeneration += 1
        queuedConnect = nil
        queuedConnectFallback?.invalidate()
        queuedConnectFallback = nil
        cancelCompletion = nil
        cancelPendingID = nil
        cancelUnresolvedLogged = false
        clear()
        if let p, central.state == .poweredOn {
            startCancel(for: p, completion: nil)
        }
    }

    /// 0.83 (94)：按原厂 DigitalKeyService.a()，断开 GATT 前先发 03/01 APP_BLE_DISCONNECT(03)；
    /// 已就绪且已有会话密钥时才发送，发送失败直接按原流程断开。
    private func sendAppBleDisconnectIfPossible() -> Bool {
        guard ready, peripheral?.state == .connected, keyProvider?.k2 != nil, keyProvider?.iv != nil else { return false }
        let cmd = IccdCommands.appStatusNotify(0x03)
        do {
            try send(msgId: cmd.msgId, cmdId: cmd.cmdId, tlv: cmd.tlv,
                     encrypted: cmd.encrypted, isRequest: cmd.isRequest, isAsync: cmd.isAsync)
            return true
        } catch {
            return false
        }
    }

    /// 0.82：先本地清理并取消旧连接，等系统 didDisconnect 后再回调；带 1.5 秒兜底，保证自动重连只发起一次。
    /// 0.83 (94)：notifyingVehicle=true 时先发 03/01 蓝牙断开(03)，延迟 0.15 秒后再清理并取消连接。
    func disconnectForReconnect(notifyingVehicle: Bool = false, _ completion: @escaping (Bool) -> Void) {
        guard let p = peripheral else { completion(true); return }
        let start: () -> Void = { [weak self] in
            guard let self else { return }
            guard self.peripheral === p else { completion(true); return }
            self.queuedConnect = nil
            self.queuedConnectFallback?.invalidate()
            self.queuedConnectFallback = nil
            self.clear()
            guard self.central.state == .poweredOn else { completion(false); return }
            self.startCancel(for: p, completion: completion)
        }
        if notifyingVehicle, sendAppBleDisconnectIfPossible() {
            pendingAppDisconnectGeneration += 1
            let generation = pendingAppDisconnectGeneration
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                guard let self else { completion(false); return }
                guard self.pendingAppDisconnectGeneration == generation else { completion(false); return }
                start()
            }
        } else {
            start()
        }
    }

    private func cancelAllTimers() {
        for timer in cancelTimers.values { timer.invalidate() }
        cancelTimers.removeAll()
    }

    private func scheduleCancelCheck(for peripheral: CBPeripheral, delay: TimeInterval = 1.5) {
        cancelTimers[peripheral.identifier]?.invalidate()
        cancelTimers[peripheral.identifier] = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            self?.resolveCancelTimeout(for: peripheral)
        }
    }

    /// 0.98（E66/E67）：恢复、重连、主动取消共用的唯一取消入口；同一外设重复调用只更新同一条取消记录。
    private func startCancel(for peripheral: CBPeripheral, completion: ((Bool) -> Void)? = nil) {
        let id = peripheral.identifier
        if cancelGate.isUnresolved(id) {
            if peripheral.state == .disconnected {
                _ = cancelGate.confirmUnresolvedDisconnected(id)
                cancelUnresolvedAt.removeValue(forKey: id)
                onRawDiag?("CANCEL unresolved cleared by state=disconnected")
            } else if let since = cancelUnresolvedAt[id],
                      MonotonicClock.now() - since >= Self.cancelUnresolvedCooldown {
                if cancelGate.releaseUnresolvedForRetry(id) {
                    cancelUnresolvedAt.removeValue(forKey: id)
                    onRawDiag?("CANCEL unresolved released for retry state=\(peripheral.state.rawValue)")
                    onLog("旧连接取消未确认已冷却，按新尝试重新连接")
                }
            } else {
                onRawDiag?("CANCEL unresolved still pending state=\(peripheral.state.rawValue)")
                completion?(false)
                return
            }
        }
        if let completion {
            guard central.state == .poweredOn else { completion(false); return }
            cancelCompletion = completion
            cancelPendingID = id
            cancelUnresolvedLogged = false
        }
        cancelGate.request(id)
        guard cancelGate.isPending(id) else {
            completion?(false)
            return
        }
        cancelUnresolvedAt.removeValue(forKey: id)
        scheduleCancelCheck(for: peripheral, delay: 1.5)
        if central.state == .poweredOn {
            central.cancelPeripheralConnection(peripheral)
        }
    }

    private func completeCancelResolution(for id: UUID, resolved: Bool, alreadyAcknowledged: Bool) {
        cancelTimers[id]?.invalidate()
        cancelTimers.removeValue(forKey: id)
        if resolved {
            cancelUnresolvedAt.removeValue(forKey: id)
        } else {
            cancelUnresolvedAt[id] = MonotonicClock.now()
        }
        if cancelPendingID == id {
            finishCancel(success: resolved, alreadyAcknowledged: alreadyAcknowledged)
        } else if resolved {
            flushQueuedConnectIfPossible()
        } else {
            abortQueuedConnectIfUnresolved(id)
        }
    }

    /// 0.98（E66 复查）：成功才调用成功闭包并放行排队连接；未确认必须走成功=false 并保留 unresolved 限制。
    private func finishCancel(success: Bool, alreadyAcknowledged: Bool = false) {
        if let id = cancelPendingID {
            cancelTimers[id]?.invalidate()
            cancelTimers.removeValue(forKey: id)
            if !alreadyAcknowledged, success { _ = cancelGate.acknowledge(id) }
        }
        cancelPendingID = nil
        cancelUnresolvedLogged = false
        let done = cancelCompletion
        cancelCompletion = nil
        done?(success)
        if success { flushQueuedConnectIfPossible() }
    }

    private func abortQueuedConnectIfUnresolved(_ id: UUID) {
        guard let queued = queuedConnect, queued.peripheralID == id else { return }
        queuedConnect = nil
        queuedConnectFallback?.invalidate()
        queuedConnectFallback = nil
        clear()
        onRawDiag?("CANCEL unresolved queued request aborted")
        onLog("旧连接取消结果未确认，已停止本次排队连接请求，等待系统状态恢复")
        onFailure?("蓝牙状态", nil, nil)
    }

    /// 0.98（E55/E66）：取消确认超时后先核对系统外设状态；已断开才确认成功；仍有额度才重新取消；
    /// 额度用完只停止主动取消并保留未确认限制，不得当成成功闭包或提交新连接。
    private func resolveCancelTimeout(for peripheral: CBPeripheral) {
        let id = peripheral.identifier
        guard cancelGate.isPending(id) else {
            cancelTimers[id]?.invalidate()
            cancelTimers.removeValue(forKey: id)
            return
        }
        let outcome = cancelGate.timeout(id, systemDisconnected: peripheral.state == .disconnected)
        switch outcome {
        case .resolved:
            onRawDiag?("CANCEL timeout resolved state=disconnected")
            onLog("旧连接取消确认超时，系统状态已断开，继续后续连接")
            completeCancelResolution(for: id, resolved: true, alreadyAcknowledged: true)
        case .retryCancel:
            onRawDiag?("CANCEL timeout retry state=\(peripheral.state.rawValue) n=\(cancelGate.attemptsUsed(id))")
            onLog("旧连接取消确认超时，系统仍未断开，重新取消")
            central.cancelPeripheralConnection(peripheral)
            scheduleCancelCheck(for: peripheral, delay: 1.5)
        case .unresolved:
            onRawDiag?("CANCEL timeout unresolved state=\(peripheral.state.rawValue)")
            onLog("旧连接取消结果未确认，停止本次主动取消并限制新连接，等待系统状态恢复")
            completeCancelResolution(for: id, resolved: false, alreadyAcknowledged: false)
        }
    }

    private lazy var rke = RKEFlow(onEvent: { [weak self] event in self?.onRKE?(event) },
                                   log: { [weak self] in self?.onLog($0) })

    @discardableResult
    func startRKE(_ action: IccdCommands.RKEAction?, authenticationRandom: Data) -> Bool {
        rke.start(action, authenticationRandom: authenticationRandom) { [weak self] command in
            guard let self else { throw IccdError.notConnected }
            try self.send(msgId: command.msgId, cmdId: command.cmdId, tlv: command.tlv,
                          encrypted: command.encrypted, isRequest: command.isRequest, isAsync: command.isAsync)
        }
    }

    // MARK: - 0.73 车端测距广播（peripheral 角色）

    /// 收到车端 02/01 测距请求后调用：官方会回 RangingLocation 并开始 FFFD + 设备名广播。
    func startRangingAdvertise(localName: String) {
        rangingLocalName = localName
        rangingWanted = true
        if rangingManager == nil {
            rangingManager = CBPeripheralManager(delegate: self, queue: .main)
        } else {
            startRangingAdvertiseIfReady()
        }
        onLog("请求开始车端测距广播")
        onRawDiag?("ADV request service=FFFD localName=\(localName.isEmpty ? 0 : 1)")
    }

    func stopRangingAdvertise() {
        rangingWanted = false
        if let pm = rangingManager, pm.isAdvertising { pm.stopAdvertising() }
        if rangingAdvertising {
            rangingAdvertising = false
            onLog("已停止车端测距广播")
            onRawDiag?("ADV stopped")
            onRangingAdvertise?("stopped")
        }
    }

    private func startRangingAdvertiseIfReady() {
        guard rangingWanted, let pm = rangingManager, pm.state == .poweredOn, !rangingAdvertising else { return }
        let service = CBUUID(string: "0000FFFD-0000-1000-8000-00805f9b34fb")
        var data: [String: Any] = [CBAdvertisementDataServiceUUIDsKey: [service]]
        if !rangingLocalName.isEmpty { data[CBAdvertisementDataLocalNameKey] = rangingLocalName }
        if pm.isAdvertising { pm.stopAdvertising() }
        pm.startAdvertising(data)
    }

    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        if peripheral.state == .poweredOn {
            startRangingAdvertiseIfReady()
        } else {
            if rangingAdvertising {
                rangingAdvertising = false
                onRawDiag?("ADV stopped state=\(peripheral.state.rawValue)")
                onRangingAdvertise?("stopped")
            }
            onLog("车端测距广播蓝牙状态 \(peripheral.state.rawValue)")
        }
    }

    func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: Error?) {
        if let error {
            let code = (error as NSError).code
            onLog("车端测距广播启动失败 错误码 \(code)")
            onRawDiag?("ADV failed code=\(code)")
            onRangingAdvertise?("failed")
        } else if rangingWanted {
            rangingAdvertising = true
            onLog("已开始车端测距广播（FFFD）")
            onRawDiag?("ADV started service=FFFD")
            onRangingAdvertise?("started")
        } else {
            peripheral.stopAdvertising()
        }
    }

    private func deliver(_ flags: UInt8, _ seq: UInt8, _ payload: Data) {
        let consumed = rke.handle(flags: flags, payload: payload) { data in
            guard let key = keyProvider?.k2, let iv = keyProvider?.iv else { return nil }
            return try? CryptoUtils.aesCBCCryptICCE(data, key: key, iv: iv, encrypt: false)
        }
        if consumed { return }
        // 0.68：按官方 d_b_Parser 对加密单帧用 k2/iv 解密（明文前 2 字节为 msgId/cmdId）；
        // 解密失败保持原样交给上层（只记录，不崩）。
        if flags & IccdFramer.Flags.encrypted != 0,
           let key = keyProvider?.k2, let iv = keyProvider?.iv,
           let plain = try? CryptoUtils.aesCBCCryptICCE(payload, key: key, iv: iv, encrypt: false) {
            onRawDiag?("RX-DEC len=\(plain.count) hex=\(plain.hexString)")
            onFrame?(flags, seq, plain)
            return
        }
        onFrame?(flags, seq, payload)
    }

    private func clear() {
        stopRangingAdvertise()
        scanTarget = nil
        if central.isScanning { central.stopScan() }
        rke.reset()
        timeout?.invalidate()
        timeout = nil
        peripheral?.delegate = nil
        peripheral = nil
        writeChar = nil
        notifyChars = []
        pendingServices = 0
        ready = false
        rssiRequestPending = false
        readiness.markClosed()
        if let generation = activeAttemptGeneration {
            linkAttempt.reset(generation: generation)
        } else {
            linkAttempt.reset()
        }
        activeAttemptGeneration = nil
        setConnectStage(.idle)
        connecting = false
        subscribing = false
        IccdFramer.reset()
        onLinkChange?(false)
    }

    private func fail(_ message: String, phase: String? = nil, domain: String? = nil, code: Int? = nil) {
        disconnect()
        report?(.disconnected, message)
        onLog(message)
        if let phase { onFailure?(phase, domain, code) }
    }

    /// 0.93（E26）：didConnect 后启动独立的 20 秒 GATT 初始化超时；服务/特征/订阅完成后由 publishReady 取消。
    private func armGattInitTimeout() {
        timeout?.invalidate()
        timeout = Timer.scheduledTimer(withTimeInterval: Self.gattInitTimeout, repeats: false) { [weak self] _ in
            self?.fail("连接或订阅超时", phase: "超时")
        }
        onLog("已连接，GATT 初始化超时 \(Int(Self.gattInitTimeout)) 秒")
    }

    /// 发送一条 ICCE 命令；encrypted=true 时用会话密钥 AES-128-CBC 加密
    func send(msgId: UInt8, cmdId: UInt8, tlv: Data,
              encrypted: Bool = false, isRequest: Bool = false, isAsync: Bool = false) throws {
        guard ready, let peripheral, peripheral.state == .connected else {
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
        let target: CBCharacteristic
        let writeType: CBCharacteristicWriteType
        if let w = writeChar {
            target = w
            writeType = w.properties.contains(.write) ? .withResponse : .withoutResponse
        } else if let n = notifyChars.first(where: { $0.uuid == Self.notifyUUID }) ?? notifyChars.first {
            // 车端未暴露写特征时的实验回退：向通知特征无响应写入。
            target = n
            writeType = .withoutResponse
            onLog("无写特征，尝试向通知特征写入")
        } else {
            throw IccdError.notConnected
        }
        onRawDiag?("TX msg=\(msgId) cmd=\(cmdId) frames=\(frames.map { $0.hexString }.joined(separator: " "))")
        for f in frames {
            peripheral.writeValue(f, for: target, type: writeType)
        }
        onLog("发送 \(frames.count) 帧 msgId=\(msgId) cmdId=\(cmdId) enc=\(encrypted)")
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            if scanTarget != nil {
                central.scanForPeripherals(withServices: nil)
                if central.isScanning { report?(.scanning, "正在查找已记住的目标") }
                else { fail("无法开始扫描") }
            }
            flushQueuedConnectIfPossible()
        case .unknown, .resetting:
            onLog("ICCE 蓝牙状态: \(central.state.rawValue)（等待系统蓝牙就绪）")
        default:
            let wasConnecting = connecting || queuedConnect != nil
            clear()
            queuedConnect = nil
            queuedConnectFallback?.invalidate()
            queuedConnectFallback = nil
            cancelAllTimers()
            cancelGate.clearAll()
            cancelUnresolvedAt.removeAll()
            cancelPendingID = nil
            cancelUnresolvedLogged = false
            if cancelCompletion != nil { finishCancel(success: false, alreadyAcknowledged: true) }
            report?(.disconnected, central.state == .unauthorized ? "请在设置中允许蓝牙访问" : "蓝牙不可用，请检查系统设置")
            if wasConnecting { onFailure?("蓝牙状态", nil, nil) }
        }
        onLog("ICCE 蓝牙状态: \(central.state.rawValue)")
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String : Any]) {
        let restored = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] ?? []
        onRawDiag?("RESTORE icce peripherals=\(restored.count)")
        onRestoreState?(restored.map { $0.identifier })
        guard !restored.isEmpty else {
            onLog("系统恢复 ICCE 蓝牙管理器，等待重新命中本车广播")
            return
        }
        // 0.86：恢复出的旧 GATT 连接没有本进程的 ICCE 会话密钥；取消旧连接，交给无感循环重新扫描并认证。
        onLog("系统恢复 ICCE 旧连接，取消后等待重新认证")
        for p in restored {
            p.delegate = nil
            // 0.98（E66）：恢复外设也走统一取消流程：登记标记 + 计时超时核对系统状态；多个外设各自独立。
            startCancel(for: p)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard self.peripheral === peripheral else { return }
        guard let generation = activeAttemptGeneration, linkAttempt.isCurrent(generation) else {
            onRawDiag?("IGNORED stale connect callback")
            onLog("忽略旧连接的连接回调（不是当前尝试）")
            return
        }
        guard linkAttempt.acceptDidConnect(generation: generation) else {
            onRawDiag?("IGNORED duplicate connect callback")
            onLog("忽略重复的连接回调")
            return
        }
        setConnectStage(.systemConnected)
        readiness.connected()
        onProgress?("系统已连接", "等待服务发现")
        onLog("已连接，开始发现服务")
        armGattInitTimeout()
        peripheral.discoverServices(nil)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        if acknowledgePendingCancel(for: peripheral) { return }
        if cancelCompletion != nil { finishCancel(success: false); return }
        guard self.peripheral === peripheral else { return }
        // 0.98（E55）：已连上后迟到的连接失败，或外设状态仍非断开，都不能清掉当前有效链路。
        guard peripheral.state == .disconnected else {
            onRawDiag?("IGNORED stale connect failure state=\(peripheral.state.rawValue)")
            onLog("忽略迟到或状态不符的连接失败回调")
            return
        }
        guard let generation = activeAttemptGeneration, linkAttempt.acceptDidFail(generation: generation) else {
            onRawDiag?("IGNORED stale connect failure")
            onLog("忽略旧连接的失败回调（不是当前尝试）")
            return
        }
        let ns = error as NSError?
        onRawDiag?("CONNECTFAIL domain=\(FieldPrivacy.domain(ns?.domain)) code=\(FieldPrivacy.codeText(ns?.code))")
        clear()
        report?(.disconnected, "连接失败，请重试")
        onLog("连接失败，错误域 \(FieldPrivacy.domain(ns?.domain)) 错误码 \(FieldPrivacy.codeText(ns?.code))")
        onFailure?("连接", ns?.domain, ns?.code)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        if acknowledgePendingCancel(for: peripheral) { return }
        if cancelCompletion != nil { finishCancel(success: false); return }
        guard self.peripheral === peripheral else { return }
        // 0.98（E55）：新连接已连接/正在连接时，旧连接迟到的断开回调不能误清新链路。
        guard peripheral.state == .disconnected else {
            onRawDiag?("IGNORED stale disconnect state=\(peripheral.state.rawValue)")
            onLog("忽略过期或迟到的断开回调")
            return
        }
        // 0.97 后续（E48）：生产回调使用当前尝试代号做归属校验，不只依赖布尔或对象身份。
        guard let generation = activeAttemptGeneration,
              linkAttempt.acceptsDisconnect(generation: generation),
              linkAttempt.acceptDidDisconnect(generation: generation) else {
            onRawDiag?("IGNORED stale disconnect")
            onLog("忽略旧连接取消回调（新连接尚未建立）")
            return
        }
        let ns = error as NSError?
        onRawDiag?("LINKLOST domain=\(FieldPrivacy.domain(ns?.domain)) code=\(FieldPrivacy.codeText(ns?.code))")
        clear()
        report?(.disconnected, "连接已断开")
        onLog("蓝牙已断开，错误域 \(FieldPrivacy.domain(ns?.domain)) 错误码 \(FieldPrivacy.codeText(ns?.code))")
        onFailure?("断开", ns?.domain, ns?.code)
    }

    /// 0.97（E41/E37）：这个回调是否只是旧连接取消的确认；是新连接真正回调则返回 false。
    private func acknowledgePendingCancel(for peripheral: CBPeripheral) -> Bool {
        let id = peripheral.identifier
        guard cancelGate.acknowledge(id) else { return false }
        cancelUnresolvedAt.removeValue(forKey: id)
        cancelTimers[id]?.invalidate()
        cancelTimers.removeValue(forKey: id)
        if cancelPendingID == id {
            finishCancel(success: true, alreadyAcknowledged: true)
        } else {
            onRawDiag?("IGNORED stale disconnect")
            onLog("收到旧连接取消确认（不作用于后续新连接）")
            flushQueuedConnectIfPossible()
        }
        return true
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard self.peripheral === peripheral else { return }
        rssiRequestPending = false
        guard error == nil else { return }
        onConnectionRSSI?(RSSI.intValue)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard self.peripheral === peripheral else { return }
        let services = peripheral.services ?? []
        onLog("发现服务 " + services.map { $0.uuid.uuidString }.joined(separator: ","))
        if let ns = error as NSError? {
            onLog("发现服务失败 错误域 \(FieldPrivacy.domain(ns.domain)) 错误码 \(ns.code)")
            return fail("未发现目标服务或服务发现失败", phase: "发现服务", domain: ns.domain, code: ns.code)
        }
        guard !services.isEmpty else {
            return fail("未发现目标服务或服务发现失败", phase: "发现服务")
        }
        setConnectStage(.serviceInit)
        readiness.servicesDiscovered(count: services.count)
        pendingServices = readiness.pendingServices
        onProgress?("服务发现完成", "等待特征发现")
        // Official DigitalKeyService scans every service: write=FFFD, notify=FFE1, read=FFFE.
        for s in services { peripheral.discoverCharacteristics(nil, for: s) }
    }

    /// E11：所有服务特征发现完且通知订阅完成只是“能力待齐”；写特征缺失时不发布完整就绪、保留连接超时。
    private func evaluateReadiness(_ peripheral: CBPeripheral) {
        guard self.peripheral === peripheral else { return }
        readiness.update(pending: pendingServices, hasWrite: writeChar != nil,
                         notifyTotal: notifyChars.count,
                         notifyReady: notifyChars.filter { $0.isNotifying }.count)
        switch readiness.evaluate() {
        case .none:
            if readiness.state == .waitingNotify {
                onProgress?("特征发现完成", "等待通知订阅结果")
            }
        case .rediscover:
            onProgress?("通知已订阅（写特征缺失）", "等待写特征/重新发现服务")
            onLog("通知已订阅，写特征缺失；重新发现服务")
            peripheral.discoverServices(nil)
        case .missingBounded:
            onProgress?("通知已订阅（写特征缺失）", "等待写特征/重新发现服务")
            onLog("写特征仍缺失，保留连接超时等待；未发布完整就绪")
        case .publishReady:
            timeout?.invalidate()
            timeout = nil
            ready = true
            connecting = false
            setConnectStage(.ready)
            onProgress?("GATT完整就绪", "等待认证帧")
            onLinkChange?(true)
            if report != nil {
                report?(.connected, "仅蓝牙链路，钥匙未认证")
            }
            onLog("GATT 就绪，通知已订阅且写特征就绪（未认证）")
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard self.peripheral === peripheral else { return }
        let chars = service.characteristics ?? []
        let desc = chars.map { c -> String in
            let descriptors = (c.descriptors ?? []).map { $0.uuid.uuidString }.joined(separator: ",")
            return "\(c.uuid.uuidString)=\(c.properties.rawValue)" + (descriptors.isEmpty ? "" : "[d:\(descriptors)]")
        }.joined(separator: " ")
        onLog("特征 \(service.uuid.uuidString): \(desc.isEmpty ? "无" : desc)")
        if pendingServices > 0 { pendingServices -= 1 }
        if let ns = error as NSError? {
            onLog("发现特征失败 错误域 \(FieldPrivacy.domain(ns.domain)) 错误码 \(ns.code)")
            return fail("发现服务特征失败", phase: "发现特征", domain: ns.domain, code: ns.code)
        }
        if writeChar == nil, let w = chars.first(where: { $0.uuid == Self.writeUUID }) { writeChar = w }
        // 官方同时订阅 FFE1（配对通知）与 FFFE（车端认证/测距数据）；这里订阅所有 notify/indicate 特征。
        for c in chars where c.properties.contains(.notify) || c.properties.contains(.indicate) {
            if !notifyChars.contains(where: { $0 === c }) {
                notifyChars.append(c)
                onLog("订阅通知 \(c.uuid.uuidString)")
                // E16C：订阅请求发出即记诊断（请求后未等到结果就断开也能看到“请求后未收到结果”）。
                onNotifyDiag?(.subscribeRequested(source: notifySource(c)), notifyRoundToken)
                peripheral.setNotifyValue(true, for: c)
            }
        }
        evaluateReadiness(peripheral)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard self.peripheral === peripheral,
              notifyChars.contains(where: { $0 === characteristic }) else { return }
        let source = notifySource(characteristic)
        if let error {
            let ns = error as NSError
            onLog("通知订阅失败 \(characteristic.uuid.uuidString) 错误域 \(FieldPrivacy.domain(ns.domain)) 错误码 \(ns.code)")
            onNotifyDiag?(.subscribeFailed(source: source, domain: ns.domain, code: ns.code), notifyRoundToken)
            return fail("通知订阅失败或中断", phase: "订阅", domain: ns.domain, code: ns.code)
        }
        guard characteristic.isNotifying else {
            onNotifyDiag?(.subscribeFailed(source: source, domain: nil, code: nil), notifyRoundToken)
            return fail("通知订阅失败或中断", phase: "订阅")
        }
        onNotifyDiag?(.subscribeOK(source: source), notifyRoundToken)
        evaluateReadiness(peripheral)
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard self.peripheral === peripheral else { return }
        if let error {
            let ns = error as NSError
            onLog("写入失败 错误域 \(FieldPrivacy.domain(ns.domain)) 错误码 \(ns.code)")
            onFailure?("写入", ns.domain, ns.code)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didModifyServices invalidatedServices: [CBService]) {
        guard self.peripheral === peripheral,
              invalidatedServices.contains(where: { $0.uuid == Self.serviceUUID }) else { return }
        fail("钥匙服务已失效，请重新连接", phase: "服务已失效")
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        // The home indicator needs subscription state only.
        guard report == nil else { return }
        guard self.peripheral === peripheral,
              notifyChars.contains(where: { $0 === characteristic }) else { return }
        let source = notifySource(characteristic)
        if let error {
            let ns = error as NSError
            onLog("接收通知错误 错误域 \(FieldPrivacy.domain(ns.domain)) 错误码 \(ns.code)")
            onNotifyDiag?(.receiveFailed(source: source, domain: ns.domain, code: ns.code), notifyRoundToken)
            return
        }
        guard let data = characteristic.value else { return }
        onRawDiag?("RX \(source) len=\(data.count) hex=\(data.hexString)")
        // E18：官方 DigitalKeyService 在 FFE1 收到 0x20 时触发本机计算配对码并显示；这里仅触发刷新，0.63 额外记状态字节便于诊断。
        if source == "FFE1", data.count == 1 {
            onLog("FFE1 状态 \(String(format: "%02x", data[0]))")
            if data[0] == 0x20 { onPairingCodeHint?() }
        }
        guard let parsed = IccdFramer.parse(data) else {
            let outcome: NotifyParseOutcome = IccdFramer.lastParseBuffered ? .buffered : .failed
            onNotifyDiag?(.received(source: source, length: data.count, parse: outcome), notifyRoundToken)
            // E16：临时日志统一经正式格式化入口，只含来源类别/长度类别/解析类别，不输出原始字节、帧头或内容。
            onLog(FieldSession.notifyLogLine(source: source, length: data.count, parse: outcome))
            return
        }
        onNotifyDiag?(.received(source: source, length: data.count, parse: .complete), notifyRoundToken)
        onLog(FieldSession.notifyLogLine(source: source, length: data.count, parse: .complete))
        deliver(parsed.flags, parsed.seq, parsed.payload)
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
