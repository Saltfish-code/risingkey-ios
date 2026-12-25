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
        targetSuffix = suffix.map { String($0.suffix(12)).uppercased() }
        if central.state == .poweredOn {
            startScan()
        } else {
            onLog("蓝牙状态: \(central.state.rawValue)")
        }
    }

    func stop() {
        scanning = false
        if central.isScanning {
            central.stopScan()
        }
        onLog("已停止扫描")
    }

    private func startScan() {
        guard !scanning else { return }
        // 车广播不带已知 service UUID，所以 withServices 必须传 nil。
        // iOS 26 + Live Activity 允许后台这样扫描并关闭去重过滤。
        central.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        scanning = true
        onLog("开始扫描，目标后缀: \(targetSuffix ?? "任意（记录全部）")")
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        onLog("蓝牙状态变化: \(central.state.rawValue)")
        if central.state == .poweredOn {
            startScan()
        } else if scanning {
            scanning = false
        }
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String : Any]) {
        onLog("系统恢复了蓝牙扫描会话")
        scanning = true
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {
        guard let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String else { return }
        let upper = name.uppercased()
        let matched = targetSuffix.map { upper.hasSuffix($0) } ?? false

        if matched {
            onLog("命中车辆广播: name=\(name) rssi=\(RSSI) 时间=\(Date())")
            onTargetSeen(peripheral, name, RSSI.intValue)
        } else if targetSuffix == nil {
            onLog("广播: name=\(name) rssi=\(RSSI)")
        }
    }
}
