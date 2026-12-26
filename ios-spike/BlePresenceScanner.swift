import Foundation
import CoreBluetooth

/// 只做一件事：按车广播的 Complete Local Name 后缀识别车辆，不连接、不发指令。
/// 广播格式来自 classes.dex 的 com.fanzi.ble.TargetAdvertisement：
/// AD type 9，内容为 12 位（或 17 位）VIN/MAC 后缀的 ASCII 字符，字母不区分大小写。
final class BlePresenceScanner: NSObject, CBCentralManagerDelegate {

    private static let restoreId = "risingkey.ble.presence"

    private var central: CBCentralManager!
    private var targetSuffix: String?
    private var scanning = false
    private var requested = false
    var onStatus: ((String, Bool) -> Void)?
    var onCandidate: ((String, Int) -> Void)?

    var onLog: (String) -> Void
    var onTargetSeen: (CBPeripheral, String, Int) -> Void

    init(onLog: @escaping (String) -> Void,
         onTargetSeen: @escaping (CBPeripheral, String, Int) -> Void) {
        self.onLog = onLog
        self.onTargetSeen = onTargetSeen
        super.init()
        central = CBCentralManager(
            delegate: self,
            queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: Self.restoreId]
        )
    }

    func start(suffix: String?) {
        guard let value = ScanPolicy.suffix(suffix ?? "") else {
            stop()
            onLog("后缀必须是 12 位")
            return
        }
        targetSuffix = value.isEmpty ? nil : value.uppercased()
        requested = true
        syncState()
    }

    func stop() {
        requested = false
        targetSuffix = nil
        scanning = false
        if central.isScanning {
            central.stopScan()
        }
        onLog("已停止扫描")
    }

    private func startScan() {
        guard requested, !scanning else { return }
        // 车广播不带已知 service UUID，所以 withServices 必须传 nil。
        // iOS 26 + Live Activity 允许后台这样扫描并关闭去重过滤。
        central.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        scanning = true
        onLog(targetSuffix == nil ? "开始扫描，仅浏览广播" : "开始扫描，已指定目标")
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        syncState()
    }

    private func syncState() {
        guard requested else { return }
        let message: String
        switch central.state {
        case .poweredOn:
            startScan()
            onStatus?(targetSuffix == nil ? "浏览附近广播" : "等待车辆广播", true)
            return
        case .poweredOff: message = "请打开系统蓝牙"
        case .unauthorized: message = "请在设置 → 隐私与安全性 → 蓝牙中授权"
        case .unsupported: message = "设备不支持蓝牙扫描"
        case .resetting: message = "蓝牙正在重置"
        default: message = "等待系统蓝牙就绪"
        }
        scanning = false
        onStatus?(message, false)
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String : Any]) {
        if !requested {
            central.stopScan()
            scanning = false
        } else {
            scanning = central.isScanning
            if central.state == .poweredOn { startScan() }
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {
        guard requested, scanning, let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String else { return }
        if ScanPolicy.matches(name, target: targetSuffix) {
            onTargetSeen(peripheral, name, RSSI.intValue)
        } else if targetSuffix == nil {
            onCandidate?(name, RSSI.intValue)
        }
    }
}
