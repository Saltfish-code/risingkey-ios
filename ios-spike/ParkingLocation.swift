import CoreLocation
import Combine
import UIKit

@MainActor
final class ParkingLocation: NSObject, ObservableObject, @preconcurrency CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let changes = CLLocationManager()
    private let regionID = "r7.parking.v1"
    private var point: CLLocation?
    private var currentRegion: CLCircularRegion?
    private var awaitingPoint = false
    private var deadline: Task<Void, Never>?
    private var pointTimeout: Task<Void, Never>?
    private var walkStart: Date?
    private var origin: CLLocation?
    @Published private(set) var permission = "尚未授权"
    @Published private(set) var detail = "默认不定位。第一次到车旁前可先做步行联测。"
    @Published private(set) var hasPoint = false
    @Published private(set) var enabled = false
    @Published private(set) var walking = false
    @Published private(set) var locating = false
    @Published private(set) var inside: Bool?
    @Published private(set) var always = false
    @Published private(set) var authorized = false
    @Published private(set) var precise = false
    var log: ((String) -> Void)?
    var onArea: ((Bool) -> Void)?
    var onFix: ((Bool, ParkingPolicy.Area) -> Void)?
    var onLimit: ((_ timedOut: Bool) -> Void)?

    private struct Point: Codable { let lat: Double; let lon: Double; let accuracy: Double }
    private var file: URL {
        URL.applicationSupportDirectory.appending(path: "R7Parking.json")
    }

    override init() {
        super.init()
        if let data = try? Data(contentsOf: file),
           let p = try? JSONDecoder().decode(Point.self, from: data),
           CLLocationCoordinate2DIsValid(.init(latitude: p.lat, longitude: p.lon)) {
            point = CLLocation(coordinate: .init(latitude: p.lat, longitude: p.lon), altitude: 0, horizontalAccuracy: p.accuracy, verticalAccuracy: -1, timestamp: Date())
            hasPoint = true
            detail = "已有本机停车点，围栏默认关闭"
        }
        manager.delegate = self
        changes.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.activityType = .fitness
        manager.distanceFilter = kCLDistanceFilterNone
        // 上次进程意外结束时，清理旧会话。只有用户再次开启才监测。
        removeRegions()
        changes.stopMonitoringSignificantLocationChanges()
        refresh()
    }

    func refresh() {
        let auth = manager.authorizationStatus
        always = auth == .authorizedAlways
        authorized = always || auth == .authorizedWhenInUse
        precise = manager.accuracyAuthorization == .fullAccuracy
        switch auth {
        case .notDetermined: permission = "尚未申请"
        case .denied, .restricted: permission = "定位不可用，请检查系统设置"
        case .authorizedAlways: permission = "始终"
        case .authorizedWhenInUse: permission = "使用期间"
        @unknown default: permission = "未知"
        }
        if authorized { permission += precise ? " · 精确" : " · 大致" }
        if enabled && (!always || !precise) { disable() }
        if !authorized {
            if walking { stopWalk(); onLimit?(false) }
            if locating { endPointRequest() }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { refresh() }

    func requestAccess() {
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
        else if manager.authorizationStatus == .authorizedWhenInUse { manager.requestAlwaysAuthorization() }
    }

    func capture() {
        guard authorized, precise, !walking, !enabled, !locating else { return }
        locating = true
        awaitingPoint = true
        detail = "正在定位，请在停车点附近站定"
        manager.requestLocation()
        pointTimeout = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 25_000_000_000) } catch { return }
            guard let self, self.locating else { return }
            self.endPointRequest()
            self.detail = "未取得停车点，可在车库入口重试"
        }
    }

    private func endPointRequest() {
        pointTimeout?.cancel()
        locating = false
        awaitingPoint = false
        manager.stopUpdatingLocation()
    }

    private func store(_ location: CLLocation) {
        endPointRequest()
        guard precise, valid(location) else {
            detail = "当前定位不够准确，未覆盖停车点。可在车库入口重试"
            return
        }
        do {
            let p = Point(lat: location.coordinate.latitude, lon: location.coordinate.longitude, accuracy: location.horizontalAccuracy)
            let folder = file.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var url = file
            try JSONEncoder().encode(p).write(to: url, options: [.atomic, .completeFileProtection])
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try url.setResourceValues(values)
            point = location
            hasPoint = true
            detail = "已保存停车点 · 水平精度约 \(Int(location.horizontalAccuracy)) 米"
            log?("停车点已更新")
        } catch {
            detail = "本机保存失败，请解锁手机重试"
        }
    }

    func erase() {
        stopAll()
        do {
            if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
            point = nil
            hasPoint = false
            detail = "停车点已清除"
        } catch { detail = "停车点删除失败，请解锁后重试" }
    }

    private func removeRegions() {
        for region in manager.monitoredRegions where region.identifier == regionID {
            manager.stopMonitoring(for: region)
        }
    }

    func enable() {
        guard !enabled, !walking, !locating, precise, always, let point else { return }
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self),
              manager.maximumRegionMonitoringDistance >= ParkingPolicy.radius else {
            detail = "当前设备不能监测 150 米围栏"; return
        }
        let region = CLCircularRegion(center: point.coordinate, radius: ParkingPolicy.radius, identifier: regionID)
        region.notifyOnEntry = true
        region.notifyOnExit = true
        currentRegion = region
        enabled = true
        inside = nil
        detail = "正在确认围栏状态"
        manager.startMonitoring(for: region)
        if CLLocationManager.significantLocationChangeMonitoringAvailable() {
            changes.startMonitoringSignificantLocationChanges()
            log?("围栏和显著位置变化已请求")
        } else { log?("仅请求围栏") }
    }

    func disable() {
        guard enabled else { return }
        enabled = false
        inside = nil
        changes.stopMonitoringSignificantLocationChanges()
        if let region = currentRegion { manager.stopMonitoring(for: region) }
        currentRegion = nil
        removeRegions()
        detail = "围栏已停止，停车点仍保留在本机"
        log?("停止围栏")
    }

    func stopAll() {
        disable()
        if locating { endPointRequest(); detail = "已取消定位" }
        stopWalk()
    }

    private func areaChanged(_ value: Bool, source: String) {
        guard enabled, inside != value else { return }
        inside = value
        detail = value ? "位于停车区域内" : "位于停车区域外"
        log?(source + " · " + detail)
        onArea?(value)
    }

    func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion) {
        guard enabled, region.identifier == regionID else { return }
        manager.requestState(for: region)
    }

    func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        guard enabled, region.identifier == regionID else { return }
        if state == .unknown { detail = "区域未知，等待新定位"; return }
        areaChanged(state == .inside, source: "初始区域")
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        if region.identifier == regionID { areaChanged(true, source: "进入围栏") }
    }

    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        if region.identifier == regionID { areaChanged(false, source: "离开围栏") }
    }

    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        guard enabled else { return }
        disable()
        detail = "围栏启动失败，错误码 \((error as NSError).code)"
        log?(detail)
    }

    func startWalk() -> Bool {
        guard authorized, !enabled, !locating, !walking, UIApplication.shared.applicationState == .active else { return false }
        walking = true
        origin = nil
        walkStart = Date()
        manager.showsBackgroundLocationIndicator = true
        manager.allowsBackgroundLocationUpdates = true
        manager.startUpdatingLocation()
        detail = "步行联测中，最多 5 分钟"
        log?("步行联测开启 · " + permission + (hasPoint ? " · 有停车点" : " · 无停车点"))
        deadline = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 300_000_000_000) } catch { return }
            guard let self, self.walking else { return }
            self.stopWalk()
            self.onLimit?(true)
        }
        return true
    }

    func stopWalk() {
        guard walking else { return }
        walking = false
        deadline?.cancel()
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        origin = nil
        walkStart = nil
        detail = "步行定位已停止"
        log?(detail)
    }

    private func valid(_ fix: CLLocation) -> Bool {
        ParkingPolicy.reliable(age: -fix.timestamp.timeIntervalSinceNow, error: fix.horizontalAccuracy)
    }

    func locationManager(_ source: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let fix = locations.last else { return }
        if source === changes {
            guard enabled, valid(fix), let point else { return }
            let area = ParkingPolicy.area(distance: fix.distance(from: point), error: fix.horizontalAccuracy + point.horizontalAccuracy.clampedAccuracy)
            if area != .uncertain { areaChanged(area == .inside, source: "显著位置变化") }
            return
        }
        if awaitingPoint { store(fix); return }
        guard walking, let walkStart else { return }
        if Date().timeIntervalSince(walkStart) >= ParkingPolicy.duration {
            stopWalk(); onLimit?(true); return
        }
        let good = valid(fix) && precise && fix.timestamp >= walkStart
        if good && origin == nil { origin = fix }
        var area = ParkingPolicy.Area.uncertain
        if good, let point {
            area = ParkingPolicy.area(distance: fix.distance(from: point), error: fix.horizontalAccuracy + point.horizontalAccuracy.clampedAccuracy)
        }
        if good, let reference = point ?? origin {
            let title = hasPoint ? "距停车点" : "距联测起点"
            detail = "\(title)约 \(Int(fix.distance(from: reference))) 米 · 精度约 \(Int(fix.horizontalAccuracy)) 米"
        } else { detail = "定位精度不足，继续记录蓝牙" }
        onFix?(good, area)
    }

    func locationManager(_ source: CLLocationManager, didFailWithError error: Error) {
        guard walking || locating || enabled else { return }
        if locating { endPointRequest() }
        detail = "位置暂不可用，错误码 \((error as NSError).code)"
        log?(detail)
    }
}

private extension Double {
    var clampedAccuracy: Double { self < 0 ? 65 : self }
}
