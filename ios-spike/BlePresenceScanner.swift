import Foundation
import CoreBluetooth

/// 按本地名称筛选。一次性连通测试不发现服务、不读写特征。
/// 广播格式来自 classes.dex 的 com.fanzi.ble.TargetAdvertisement：
/// AD type 9，内容为 12 位（或 17 位）VIN/MAC 后缀的 ASCII 字符，字母不区分大小写。
final class BlePresenceScanner: NSObject, CBCentralManagerDelegate {

    private static let restoreId = "risingkey.ble.presence"

    private var central: CBCentralManager!
    private var targetSuffix: String?
    // 0.97 后续（E49）：用统一扫描状态门控，蓝牙服务重置/不可用时必须清掉内部 scanning 标志。
    private var runGate = ScannerRunGate()
    private var scanning: Bool { runGate.scanning }
    private var requested = false
    /// 0.90：低功耗暂停。requested 保持 true 以便继续接收蓝牙开关状态回调，但暂停广播扫描。
    private var scanningSuspended = false
    /// 0.90：供常驻无感判断当前是否仍在主动扫描。
    var isRequested: Bool { requested }
    // 0.98（E68 复查）：必须同时看 CBCentralManager.isScanning，不能只把“请求扫描且未暂停”当成系统正在扫描。
    var isScanningActive: Bool {
        requested && !scanningSuspended && central?.state == .poweredOn && central?.isScanning == true
    }
    var onStatus: ((String, Bool) -> Void)?
    var onCandidate: ((String, Int) -> Void)?

    var onLog: (String) -> Void
    /// E18：附带车广播 manufacturerData（AD type 0xFF payload），仅用于本机临时计算配对码，不入日志/摘要。
    var onTargetSeen: (CBPeripheral, String, Int, Data?) -> Void

    init(onLog: @escaping (String) -> Void,
         onTargetSeen: @escaping (CBPeripheral, String, Int, Data?) -> Void) {
        self.onLog = onLog
        self.onTargetSeen = onTargetSeen
        super.init()
        central = CBCentralManager(
            delegate: self,
            queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: Self.restoreId]
        )
    }

    func start(suffix: String?, suspended: Bool = false) {
        guard let value = ScanPolicy.suffix(suffix ?? "") else {
            stop()
            onLog("后缀必须是 12 位")
            return
        }
        targetSuffix = value.isEmpty ? nil : value.uppercased()
        requested = true
        scanningSuspended = suspended
        syncState()
    }

    /// 0.90 低功耗：停止扫描但保留 requested 与 CBCentralManager，以便蓝牙关闭/恢复时仍能收到 onStatus。
    func suspendScan() {
        guard requested, !scanningSuspended else { return }
        scanningSuspended = true
        endProbe()
        runGate.stopped()
        if central.isScanning { central.stopScan() }
    }

    /// 0.90：没有已知外设可挂起连接（或已知外设失败）时恢复广播扫描。
    func resumeScan() {
        guard requested, scanningSuspended else { return }
        scanningSuspended = false
        syncState()
    }

    private var probe: CBPeripheral?
    private var deadline: Timer?
    var onProbe: ((String) -> Void)?

    func testLink(_ candidate: CBPeripheral) {
        guard requested, scanning, central.state == .poweredOn,
              probe == nil, candidate.state == .disconnected else {
            onProbe?("未测试：蓝牙不可用或已有连接")
            return
        }
        probe = candidate
        deadline = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
            self?.endProbe("连接超时")
        }
        central.connect(candidate, options: nil)
    }

    func endProbe(_ message: String = "测试取消") {
        guard let device = probe else { return }
        probe = nil
        deadline?.invalidate()
        deadline = nil
        if central.state == .poweredOn { central.cancelPeripheralConnection(device) }
        onProbe?(message)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard peripheral === probe else {
            central.cancelPeripheralConnection(peripheral)
            return
        }
        endProbe("已连通，已请求断开，未发送车控报文")
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard peripheral === probe else { return }
        endProbe("连接失败，错误码 \((error as NSError?)?.code ?? -1)")
    }

    func stop() {
        let wasActive = requested || scanning || probe != nil || central.isScanning
        endProbe()
        requested = false
        scanningSuspended = false
        targetSuffix = nil
        runGate.stopped()
        if central.isScanning {
            central.stopScan()
        }
        if wasActive { onLog("已停止扫描") }
    }

    private func startScan() {
        guard requested, !scanningSuspended, runGate.begin() else { return }
        // 车广播不带已知 service UUID，所以 withServices 必须传 nil。
        // iOS 26 + Live Activity 允许后台这样扫描并关闭去重过滤。
        central.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        onLog(targetSuffix == nil ? "开始扫描，仅浏览广播" : "开始扫描，已指定目标")
    }

    func checkScan() {
        guard requested, !scanningSuspended, central.state == .poweredOn, !central.isScanning else { return }
        runGate.stopped()
        startScan()
        onLog("已重新请求扫描")
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        syncState()
    }

    private func syncState() {
        guard requested else { return }
        let message: String
        switch central.state {
        case .poweredOn:
            if !scanningSuspended { startScan() }
            onStatus?(scanningSuspended ? "低功耗待机：暂停扫描" : (targetSuffix == nil ? "浏览附近广播" : "等待车辆广播"), true)
            return
        case .unknown, .resetting:
            // 0.97（E44/E49）：CBCentralManager 初始化/重置是异步的；就绪前不当作蓝牙不可用，但要清掉内部 scanning 状态。
            runGate.bluetoothAvailabilityChanged(poweredOn: false)
            if central.state == .resetting { endProbe("蓝牙重置中") }
            onLog("扫描端蓝牙状态 \(central.state.rawValue)（等待系统蓝牙就绪）")
            onStatus?("等待系统蓝牙就绪", true)
            return
        case .poweredOff: message = "请打开系统蓝牙"
        case .unauthorized: message = "请在设置 → 隐私与安全性 → 蓝牙中授权"
        case .unsupported: message = "设备不支持蓝牙扫描"
        default: message = "等待系统蓝牙就绪"
        }
        endProbe("蓝牙中断")
        runGate.bluetoothAvailabilityChanged(poweredOn: false)
        onStatus?(message, false)
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String : Any]) {
        if let restored = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral], !restored.isEmpty {
            onLog("系统恢复扫描器，取消旧外设连接")
            for p in restored { central.cancelPeripheralConnection(p) }
        }
        if !requested {
            central.stopScan()
            runGate.stopped()
        } else {
            runGate.adopt(central.isScanning)
            if central.state == .poweredOn, !scanningSuspended { startScan() }
            onLog(scanningSuspended ? "系统恢复扫描器（低功耗暂停中）" : "系统恢复扫描器，继续查找本车广播")
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {
        guard requested, scanning, let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String else { return }
        if ScanPolicy.matches(name, target: targetSuffix) {
            let manufacturer = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
            onTargetSeen(peripheral, name, RSSI.intValue, manufacturer)
        } else if targetSuffix == nil {
            onCandidate?(name, RSSI.intValue)
        }
    }
}
