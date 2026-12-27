import UIKit
import Combine
import CoreMotion
import SwiftUI
import CoreBluetooth
import ActivityKit

@MainActor
final class R7Session: NSObject, ObservableObject, @preconcurrency CBCentralManagerDelegate {
    @Published var mode = KeyMode.unknown
    let parking = ParkingLocation()
    private var lastGeoScan = Date.distantPast
    private var geoQuiet = false
    @Published private(set) var geoEvent = ""
    @Published private(set) var geoRecorded = false
    private var geoStart: Date?
    private var geoResponses = 0
    private var geoFirst: Double?
    private var geoEnd: Task<Void, Never>?

    // Guided screens package their own captures. Keep the manual replay archive separate.
    private let archiveDiagnostics: Bool

    init(archiveDiagnostics: Bool = true) {
        self.archiveDiagnostics = archiveDiagnostics
        super.init()
        parking.log = { [weak self] line in
            guard let self else { return }
            self.geoEvent = line
            self.geoRecorded = true
            self.persist()
        }
        parking.onLimit = { [weak self] timedOut in
            guard let self, self.current?.paired == true else { return }
            self.finish(interrupted: !timedOut)
        }
        parking.onFix = { [weak self] good, area in
            guard let self, self.background, self.returnTime == nil, let start = self.start,
                  self.current?.paired == true else { return }
            self.current?.positioning.record(at: Date().timeIntervalSince(start), good: good, area: area)
        }
        parking.onArea = { [weak self] inside in self?.regionEvent(inside) }
    }

    private func regionEvent(_ inside: Bool) {
        guard running, !suspended, parking.enabled else { return }
        geoQuiet = !inside
        guard active == nil else { return }
        if !inside {
            closeBurst()
            setScanPolicy()
            persist()
            return
        }
        guard ParkingPolicy.shouldRestart(enabled: parking.enabled, running: running, paused: suspended,
            testing: active != nil, inside: inside, elapsed: Date().timeIntervalSince(lastGeoScan)) else {
            setScanPolicy()
            return
        }
        closeBurst()
        lastGeoScan = Date()
        geoStart = lastGeoScan
        geoResponses = 0
        geoFirst = nil
        setScanPolicy()
        geoEvent = "进入停车区，已请求蓝牙扫描"
        persist()
        geoEnd = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 45_000_000_000) } catch { return }
            self?.closeBurst()
        }
    }

    private func closeBurst() {
        guard geoStart != nil else { return }
        geoEnd?.cancel()
        geoStart = nil
        let first = geoFirst.map { String(format: "%.1f 秒", $0) } ?? "未收到"
        geoEvent = "区域事件后最多 45 秒 · 全部蓝牙回调 \(geoResponses) 次 · 首条 " + first
        persist()
    }

    func toggleFence() {
        guard active == nil, running, !suspended else { return }
        if parking.enabled {
            closeBurst()
            parking.disable()
            geoQuiet = false
            setScanPolicy()
        } else { parking.enable() }
    }

    func startPaired() {
        guard ready, active == nil, engine == nil, !background, parking.startWalk() else { return }
        begin(.screen, paired: true)
        if active != .screen { parking.stopWalk() }
    }

    @Published var visit = Visit()
    @Published var running = false
    @Published var status = "先开始观察，首次使用请在本机确认目标"
    @Published var activityStatus = "未启动"
    @Published var active: Trial?
    @Published var remaining = 0
    @Published var candidates: [UUID: String] = [:]
    @Published var saved = UserDefaults.standard.string(forKey: "r7LastReport.v2") ?? ""
    @Published var label = "未选目标"
    @Published var environment = "地库"
    private var reportEnvironment: String {
        ["地库", "另一车库", "室外", "室内自检"].contains(environment) ? environment : "未记录"
    }
    @Published var pocket = true
    private var manager: CBCentralManager?
    private var activity: Activity<KeyPresenceAttributes>?
    private let entryCoordinator = EntryCoordinator()
    let ownerAccess = OwnerAccess()
    var ownerAvailable: Bool { ownerAccess.stage != .unavailable }
    var providerInstalled: Bool { entryCoordinator.installed }
    private var current: Capture?
    private var start: Date?
    private var ticker: Task<Void, Never>?
    private var seen: [UUID: String] = [:]
    private var lastRefresh = Date.distantPast
    private var log: [String] = []
    private var began = Date()
    private var background = false
    private var advertised: [UUID: [CBUUID: Date]] = [:]
    private var scanServices: [CBUUID]?
    private var pulseTask: Task<Void, Never>?
    @Published private(set) var serviceCount = 0
    private var serviceRefresh = Date.distantPast

    private let steps = CMPedometer()
    private let activityHistory = CMMotionActivityManager()
    @Published private(set) var preparing = false
    @Published private(set) var needsTarget = false
    @Published var wantSteps = true
    @Published var motionHint = "首次开始时自动申请运动与健身权限"
    private var movement = false
    private var preparation: Task<Void, Never>?
    var motionBlocked: Bool {
        CMPedometer.authorizationStatus() == .denied || CMPedometer.authorizationStatus() == .restricted
    }
    @Published var remembered = UserDefaults.standard.string(forKey: "road.target") != nil
    private var lastConnected: Bool?
    var autoRunning: Bool { current?.road != nil }

    func rememberTarget() {
        guard let id = visit.target, active == nil else { return }
        UserDefaults.standard.set(id.uuidString, forKey: "road.target")
        remembered = true
    }

    func forgetTarget() {
        UserDefaults.standard.removeObject(forKey: "road.target")
        remembered = false
        select(nil)
    }

    func cancelPreparation() {
        preparation?.cancel()
        preparation = nil
        preparing = false
        needsTarget = false
    }

    func quickStart() {
        guard !preparing, active == nil, engine == nil, !background else { return }
        preparing = true
        needsTarget = false
        movement = false
        if !running { scan() }
        preparation = Task { [weak self] in
            guard let self else { return }
            // Avoid stacking two system permission prompts on a fresh install.
            for _ in 0..<100 {
                if self.ready || self.manager?.state == .poweredOff || self.manager?.state == .unauthorized || self.manager?.state == .unsupported { break }
                do { try await Task.sleep(nanoseconds: 200_000_000) } catch { return }
            }
            guard self.ready else { self.cancelPreparation(); return }
            if self.wantSteps && CMPedometer.isStepCountingAvailable() {
                if CMPedometer.authorizationStatus() == .notDetermined {
                    self.motionHint = "请允许运动与健身。拒绝后仍可测蓝牙"
                    let end = Date()
                    self.steps.queryPedometerData(from: end.addingTimeInterval(-5), to: end) { _, _ in }
                    for _ in 0..<150 {
                        if CMPedometer.authorizationStatus() != .notDetermined { break }
                        do { try await Task.sleep(nanoseconds: 200_000_000) } catch { return }
                    }
                }
                self.movement = CMPedometer.authorizationStatus() == .authorized
                self.motionHint = self.movement ? "运动已授权，返回时读取步数" : "运动未授权，本轮只测蓝牙"
            } else {
                self.motionHint = self.wantSteps ? "设备不支持计步" : "本轮已关闭计步"
            }
            for _ in 0..<100 {
                if self.ready && UIApplication.shared.applicationState == .active { break }
                do { try await Task.sleep(nanoseconds: 200_000_000) } catch { return }
            }
            guard !Task.isCancelled, self.running, self.ready, !self.background,
                  UIApplication.shared.applicationState == .active else {
                self.cancelPreparation()
                self.status = "未开始，请检查蓝牙权限并保持本页亮屏后重试"
                return
            }
            if self.visit.target == nil {
                self.needsTarget = true
                self.status = "请按车架号尾号选择车辆，选中后自动继续"
                return
            }
            await self.prepareServices()
        }
    }

    func chooseForTrial(_ id: UUID) {
        guard needsTarget, preparing, ready, !background else { return }
        select(id)
        needsTarget = false
        preparation = Task { [weak self] in await self?.prepareServices() }
    }

    private func prepareServices() async {
        status = "正在检查目标服务，请保持亮屏"
        for _ in 0..<25 {
            if !recentServices().isEmpty { break }
            do { try await Task.sleep(nanoseconds: 200_000_000) } catch { return }
        }
        guard !Task.isCancelled else { return }
        preparing = false
        guard ready, !background, UIApplication.shared.applicationState == .active else {
            status = "未能开始，请回到本页重试"
            return
        }
        runRoad()
    }

    private func runRoad() {
        guard ready, active == nil, engine == nil, !background, let id = visit.target else { return }
        let local = visit.thresholds(mode)
        let filter = !recentServices().isEmpty
        lastConnected = nil
        begin(.screen, filtered: filter)
        guard active == .screen else { return }
        current?.road = RoadTrial(target: id, band: local ?? RoadTrial.garageBand(), calibrated: local != nil)
        current?.road?.steps = movement ? "计步等待返回" : motionHint
        current?.road?.context = reportEnvironment + " · " + (pocket ? "口袋" : "手持")
        note(motionHint)
        note(filter ? "自动实测 · 目标广播服务过滤" : "自动实测 · 目标近期无服务，使用全量")
        checkConnection("锁前")
    }

    private func checkConnection(_ label: String, force: Bool = true) {
        guard let id = current?.road?.target, let manager, manager.state == .poweredOn,
              let services = scanServices, !services.isEmpty else { return }
        let found = manager.retrieveConnectedPeripherals(withServices: services).contains { $0.identifier == id }
        if force || lastConnected != found {
            current?.road?.system.append(label + (found ? " 可见" : " 未见"))
        }
        lastConnected = found
    }

    private func attachMotion(_ id: UUID, _ line: String, activity: Bool = false) {
        if current?.road?.id == id {
            if activity { current?.road?.motion = line } else { current?.road?.steps = line }
        } else if let i = visit.rows.firstIndex(where: { $0.road?.id == id }) {
            if activity { visit.rows[i].road?.motion = line } else { visit.rows[i].road?.steps = line }
            persist()
        }
    }

    private func motionSummary() {
        guard movement, let id = current?.road?.id, let start, let returnTime else { return }
        let end = min(returnTime, start.addingTimeInterval(Double(Capture.lockLimit)))
        guard end > start else { return }
        current?.road?.steps = "暂无计步结果"
        steps.queryPedometerData(from: start, to: end) { [weak self] data, _ in
            var result = "计步不可用"
            if let data {
                result = "累计 \(data.numberOfSteps.intValue) 步"
                if let d = data.distance { result += " · 步行约 \(d.intValue) 米（非离车距离）" }
            }
            let line = result
            Task { @MainActor in self?.attachMotion(id, line) }
        }
        guard CMMotionActivityManager.isActivityAvailable() else { return }
        activityHistory.queryActivityStarting(from: start, to: end, to: .main) { [weak self] items, _ in
            var events: [String] = []
            var prior = ""
            for item in items ?? [] {
                let state = item.walking ? "步行" : (item.stationary ? "静止" : "其他或未知")
                if prior == state { continue }
                prior = state
                events.append("+\(max(0, Int(item.startDate.timeIntervalSince(start))))s " + state)
            }
            let line = events.isEmpty ? "运动状态无记录" : "系统估计 " + events.joined(separator: "，")
            Task { @MainActor in self?.attachMotion(id, line, activity: true) }
        }
    }

    private func recentServices() -> [CBUUID] {
        let cutoff = Date().addingTimeInterval(-60)
        var fresh = Set<CBUUID>()
        for (id, values) in advertised where visit.target == nil || id == visit.target {
            for (service, time) in values where time >= cutoff { fresh.insert(service) }
        }
        return Array(fresh.sorted { $0.uuidString < $1.uuidString }.prefix(32))
    }

    private func trackExecution() {
        pulseTask?.cancel()
        // 只记录系统实际调度到主线程的机会，不申请额外后台运行时间。
        pulseTask = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 5_000_000_000) } catch { return }
                guard let self, self.background, self.returnTime == nil,
                      self.active == .screen, let start = self.start else { return }
                let delta = Date().timeIntervalSince(start)
                if delta >= Double(Capture.lockLimit) { return }
                self.current?.markExecution(delta)
                self.checkConnection("+\(Int(delta))s", force: false)
            }
        }
    }
    private var preflight: Date?
    private var returnTime: Date?
    @Published private(set) var lockHint = ""
    private func snapshot(_ title: String) {
        let enabled = ActivityAuthorizationInfo().areActivitiesEnabled
        let state = activity.map { String(describing: $0.activityState) } ?? "无"
        let scan = manager?.isScanning == true ? "开" : "关"
        note("\(title) · 扫描\(scan) · 实时活动系统开关 \(enabled) · 状态 \(state)")
    }

    @Published private(set) var watch: Watch?
    @Published private(set) var watchLine = ""
    @Published private(set) var watchEvent = ""
    @Published private(set) var hasProfile = UserDefaults.standard.data(forKey: "r7.watchProfile") != nil
    @Published private(set) var lowTraffic = false
    private var engine: Watch?
    private var monitor: Task<Void, Never>?
    private var lastRender = Date.distantPast
    private var lastWrite = Date.distantPast
    private var lastScanAttempt = Date.distantPast
    private var lastCard = Date.distantPast
    private var profileMode = KeyMode.unknown
    private struct WatchProfile: Codable {
        let id: UUID
        let band: SignalBand
        let group: String
    }
    private var now: TimeInterval { Date().timeIntervalSinceReferenceDate }
    var eligible: Bool { visit.thresholds(mode) != nil && active == nil && ready }
    var suspended: Bool { engine.map { $0.hold != .normal } ?? false }

    func forgetWatch() {
        UserDefaults.standard.removeObject(forKey: "r7.watchProfile")
        hasProfile = false
    }

    func rememberWatch() {
        guard let id = visit.target, let engine else { return }
        let profile = WatchProfile(id: id, band: engine.band, group: profileMode.rawValue)
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: "r7.watchProfile")
            hasProfile = true
            note("已在本机保存观察配置")
        }
    }

    func resumeProfile() {
        guard !running, let data = UserDefaults.standard.data(forKey: "r7.watchProfile"),
              let profile = try? JSONDecoder().decode(WatchProfile.self, from: data),
              let group = KeyMode(rawValue: profile.group) else { return }
        mode = group
        select(profile.id)
        label = "本机保存的观察目标"
        scan()
        beginWatch(profile.band)
    }

    func beginWatch(_ savedBand: SignalBand? = nil) {
        guard running, active == nil, engine == nil, visit.target != nil,
              let chosen = savedBand ?? visit.thresholds(mode) else { return }
        monitored = true
        profileMode = mode
        engine = Watch(band: chosen, now: now)
        lowTraffic = false
        setScanPolicy()
        present("持续观察开始 · " + mode.rawValue + " · " + chosen.summary)
        monitor = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 3_000_000_000) } catch { return }
                guard let self, self.engine != nil else { return }
                self.healthCheck()
            }
        }
    }

    func respondToReminder(_ id: UUID, confirm: Bool) -> GarageRoute? {
        guard engine?.reminder == id else { return nil }
        let open = engine?.respond(to: id, confirm: confirm && ready && !background, at: now)
        watch = engine
        return open == true ? .unlock : nil
    }

    private func healthCheck() {
        guard running, !suspended, engine != nil else { return }
        if manager?.state == .poweredOn, manager?.isScanning == false,
           Date().timeIntervalSince(lastScanAttempt) >= 15 {
            lastScanAttempt = Date()
            setScanPolicy()
            note("系统扫描停止，已重新请求")
        }
        let time = now
        if engine?.expire(at: time) == true { present("15 秒未收到有效信号，方向未知") }
        else { present(nil) }
    }

    private func setScanPolicy() {
        guard let manager, running, manager.state == .poweredOn else { return }
        if manager.isScanning { manager.stopScan() }
        guard !suspended else { return }
        manager.scanForPeripherals(withServices: scanServices,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: !(lowTraffic || (geoQuiet && parking.enabled && active == nil))])
    }

    func changeTraffic(_ reduced: Bool) {
        guard engine != nil, !suspended else { return }
        lowTraffic = reduced
        engine?.clear()
        setScanPolicy()
        present(reduced ? "低频观察 · 系统合并重复广播，可能无法判断方向" : "连续采样已恢复")
    }

    func hold(_ reason: Watch.Hold) {
        guard engine != nil else { return }
        if reason != .normal {
            closeBurst()
            parking.stopAll()
            geoQuiet = false
        }
        engine?.suspend(reason)
        setScanPolicy()
        if suspended { endActivity() } else if manager?.state == .poweredOn { startActivity() }
        status = suspended ? "扫描已暂停" : "已请求恢复，等待新广播"
        present("用户选择 · " + reason.rawValue)
    }

    private func present(_ event: String?) {
        guard let engine else { return }
        let date = Date()
        guard event != nil || date.timeIntervalSince(lastRender) >= 2 else { return }
        lastRender = date
        watch = engine
        watchLine = engine.summary(at: now)
        if let event {
            watchEvent = event
            note(event)
        }
        if !suspended && (event != nil || date.timeIntervalSince(lastCard) >= 12) {
            lastCard = date
            let seen = engine.last.map { Date(timeIntervalSinceReferenceDate: $0) }
            showActivity(engine.zone, validFor: 15, observedAt: seen ?? date)
        }
        if event != nil || date.timeIntervalSince(lastWrite) >= 30 {
            lastWrite = date
            persist()
        }
    }

    func endWatch() {
        guard let engine else { return }
        monitor?.cancel()
        note("结束 · " + engine.summary(at: now))
        self.engine = nil
        watch = nil
        lowTraffic = false
        watchLine = ""
        persist()
        status = "持续观察已结束"
        showActivity(status)
        if running { setScanPolicy() }
    }

    @Published private(set) var monitored = false
    var report: String {
        var output = ["飞凡 R7 2024 · 0.15 · iOS " + UIDevice.current.systemVersion,
                      began.formatted(date: .numeric, time: .omitted) + " · 官方状态由用户标记",
                      "逐秒首个有效 RSSI，– 为缺失"]
        if visit.rows.contains(where: { $0.road == nil }) { output.append(visit.comparison) }
        let sdk = Bundle.main.object(forInfoDictionaryKey: "DTSDKName") as? String ?? "未提供"
        output.append("SDK " + sdk + " · 低电量模式 " + (ProcessInfo.processInfo.isLowPowerModeEnabled ? "开" : "关"))
        for mode in KeyMode.allCases where visit.rows.contains(where: { $0.mode == mode }) {
            guard visit.rows.contains(where: { $0.mode == mode && $0.road == nil }) else { continue }
            output.append("普通采样 · " + mode.rawValue + " · " + visit.quality(mode) + " · " + visit.replay(mode))
        }
        for row in visit.rows {
            let target = row.road?.target ?? visit.target
            output.append(row.summary(target))
            output.append(FieldReport.interpret(row, target: target))
            if let road = row.road { output.append(road.report(row)) }
            if row.trial == .screen { output.append(FieldReport.diagnostic(row)) }
            let line = row.road == nil ? row.series(visit.target) : ""
            if !line.isEmpty { output.append(line) }
        }
        if let engine { output.append(engine.summary(at: now)) }
        return (output + log).joined(separator: "\n")
    }

    private func note(_ message: String) {
        log.append("+\(Int(Date().timeIntervalSince(began)))s " + message)
        if log.count > 80 { log.removeFirst() }
    }

    func persist() {
        guard archiveDiagnostics, monitored || geoRecorded || !visit.rows.isEmpty else { return }
        saved = report
        UserDefaults.standard.set(saved, forKey: "r7LastReport.v2")
    }

    func reset() {
        stop()
        forgetWatch()
        UserDefaults.standard.removeObject(forKey: "road.target")
        remembered = false
        parking.erase()
        geoEvent = ""
        geoRecorded = false
        monitored = false
        visit = Visit()
        label = "未选目标"
        seen = [:]
        advertised = [:]
        serviceCount = 0
        candidates = [:]
        log = []
        saved = ""
        mode = .unknown
        began = Date()
        UserDefaults.standard.removeObject(forKey: "r7LastReport")
        UserDefaults.standard.removeObject(forKey: "r7LastReport.v2")
    }

    func select(_ id: UUID?) {
        visit.target = id
        serviceCount = recentServices().count
        label = id.flatMap { seen[$0] } ?? "未选目标"
        note(id == nil ? "取消目标" : "已按本次设备标识重新整理所有时段")
        persist()
    }

    func recordDoors(_ outcome: DoorObservation) {
        guard active == nil, !preparing, let i = visit.rows.indices.last, visit.rows[i].road != nil else { return }
        visit.rows[i].road?.doors = outcome
        persist()
    }

    func skipB() {
        visit.skipped = true
        note("没有安全的临时断开选项，跳过 B")
        persist()
    }

    func scan() {
        guard !running else { return }
        if visit.rows.isEmpty && !geoRecorded { began = Date() }
        if visit.target == nil, let raw = UserDefaults.standard.string(forKey: "road.target"), let id = UUID(uuidString: raw) {
            visit.target = id
            label = "本机已记住的目标"
        }
        running = true
        status = "等待蓝牙授权"
        if manager == nil { manager = CBCentralManager(delegate: self, queue: .main) }
        else if let manager { centralManagerDidUpdateState(manager) }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard running, !suspended else { return }
        if central.state == .poweredOn {
            startActivity()
            if !central.isScanning {
                setScanPolicy()
            }
            status = "正在被动观察 · 不连接、不发车控报文"
        } else {
            entryCoordinator.invalidate()
            engine?.clear()
            if engine != nil { present("蓝牙不可用，清除方向判断") }
            finish(interrupted: true)
            if central.state == .unauthorized { status = "请在设置 → 隐私与安全性 → 蓝牙中授权" }
            else if central.state == .poweredOff { status = "请打开手机蓝牙" }
            else { status = "蓝牙暂不可用，状态 \(central.state.rawValue)" }
            endActivity()
        }
        note(status)
    }

    func stop() {
        cancelPreparation()
        running = false
        closeBurst()
        parking.stopAll()
        geoQuiet = false
        endWatch()
        finish(interrupted: true)
        manager?.stopScan()
        running = false
        endActivity()
        status = "观察已停止"
        note(status)
        persist()
    }

    var ready: Bool { running && manager?.state == .poweredOn && manager?.isScanning == true }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard running, !suspended else { return }
        if let geoStart {
            let delay = Date().timeIntervalSince(geoStart)
            if delay < 45 {
                geoResponses += 1
                if geoFirst == nil { geoFirst = delay; persist() }
            } else { closeBurst() }
        }
        let id = peripheral.identifier
        if engine != nil {
            guard id == visit.target else { return }
            let time = now
            let change = engine?.observe(RSSI.intValue, at: time, background: background)
            present(change)
            return
        }
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let now = Date()
        let services = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []
        if !background && active == nil {
            if !services.isEmpty && (advertised.count < 250 || advertised[id] != nil) {
                for service in services.prefix(32) where (advertised[id]?.count ?? 0) < 32 || advertised[id]?[service] != nil {
                    advertised[id, default: [:]][service] = now
                }
            }
            if now.timeIntervalSince(serviceRefresh) >= 1 {
                serviceRefresh = now
                serviceCount = recentServices().count
            }
        }
        if let name, !name.isEmpty, (seen.count < 250 || seen[id] != nil) {
            seen[id] = name
            if !background && now.timeIntervalSince(lastRefresh) >= 1 {
                lastRefresh = now
                candidates = seen
            }
        }
        if active == .screen {
            if let returned = returnTime {
                if now.timeIntervalSince(returned) < 6 { current?.after += 1
                    if current?.road?.target == id { current?.road?.after += 1 }
                }
                return
            }
            if start == nil {
                if let preflight, now.timeIntervalSince(preflight) < 6 { current?.before += 1
                    if current?.road?.target == id { current?.road?.baseline += 1 }
                }
                return
            }
        }
        guard let start, let active, background == (active == .screen) else { return }
        let elapsed = now.timeIntervalSince(start)
        current?.add(id, name: name, rssi: RSSI.intValue, elapsed: elapsed, hasService: !services.isEmpty)
        if background && returnTime == nil {
            let previous = current?.road?.live.events.count
            current?.road?.receive(id, rssi: RSSI.intValue, elapsed: elapsed)
            if let road = current?.road, road.live.events.count != previous,
               let event = road.live.events.last, current?.truncated == false {
                let request = EntryRequest(id: UUID(), target: id, action: event.action, time: ProcessInfo.processInfo.systemUptime)
                let trialID = road.id
                Task { [weak self] in
                    guard let self, self.background, self.returnTime == nil, self.current?.road?.id == trialID else { return }
                    let outcome = await self.entryCoordinator.handle(request)
                    let line = String(format: "+%.2fs ", event.time) + outcome.rawValue
                    if self.current?.road?.id == trialID {
                        self.current?.road?.decisions.append(line)
                    } else if let index = self.visit.rows.firstIndex(where: { $0.road?.id == trialID }) {
                        self.visit.rows[index].road?.decisions.append(line)
                        self.persist()
                    }
                }
            }
        }
    }

    func begin(_ trial: Trial, filtered: Bool = false, paired: Bool = false) {
        guard engine == nil, active == nil, ready, !background else { return }
        if filtered {
            let values = recentServices()
            serviceCount = values.count
            guard trial == .screen, !values.isEmpty else {
                status = "近 60 秒未发现可用于筛选的服务，保留全量扫描"
                return
            }
            scanServices = values
        }
        if mode == .disconnected { visit.skipped = false }
        current = Capture(mode: mode, trial: trial)
        current?.paired = paired
        current?.filtered = filtered
        current?.filterCount = scanServices?.count ?? 0
        active = trial
        if trial != .screen && parking.enabled { setScanPolicy() }
        note("\(mode.rawValue) \(trial.rawValue) · \(reportEnvironment) · " + (pocket ? "口袋" : "手持"))
        if trial == .screen {
            startActivity()
            // 在前台、请求实时活动之后重新发起单次扫描，避免沿用旧扫描状态。
            setScanPolicy()
            preflight = Date()
            returnTime = nil
            status = "保持亮屏，先检查前台回调"
            if !paired { note(current?.strategy ?? "扫描") }
            snapshot("锁前")
            lockHint = "请亮屏等 6 秒，看到提示再锁屏"
            ticker = Task { [weak self] in
                do { try await Task.sleep(nanoseconds: 6_000_000_000) } catch { return }
                guard let self, self.active == .screen, self.start == nil else { return }
                let count = self.current?.before ?? 0
                self.status = "锁前 6 秒收到 \(count) 次"
                self.lockHint = count == 0 ? "前台无回调，请检查蓝牙后重试" : "现在锁屏。室内等 2 分钟，车旁往返约 45 秒。"
                if let road = self.current?.road {
                    self.lockHint = road.baseline == 0 ? "锁前未见目标，建议靠近核对或中断重试" : "现在锁屏，走远再返回。到车旁稍候再拿手机，回本页等 6 秒"
                }
                self.showActivity("待锁屏 · 若询问请允许", validFor: 240)
            }
            return
        }
        start = Date()
        remaining = 20
        status = "亮屏站定 · " + trial.rawValue
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 250_000_000) } catch { return }
                guard let self, let start = self.start else { return }
                let elapsed = Int(Date().timeIntervalSince(start))
                if elapsed >= 20 { self.finish(); return }
                self.remaining = 20 - max(0, elapsed)
            }
        }
    }

    func finish(interrupted: Bool = false) {
        entryCoordinator.invalidate()
        ticker?.cancel()
        pulseTask?.cancel()
        guard var row = current else { return }
        if row.paired { parking.stopWalk() }
        if row.road != nil && returnTime == nil { row.road?.steps = "未完成返回复核" }
        let duration = row.trial == .screen ? Capture.lockLimit : 20
        let stopTime = returnTime ?? Date()
        row.wallSeconds = max(0, Int(stopTime.timeIntervalSince(start ?? stopTime)))
        row.seconds = min(duration, row.wallSeconds)
        if let returnTime { row.secondsAfter = min(6, max(0, Int(Date().timeIntervalSince(returnTime)))) }
        preflight = nil
        returnTime = nil
        lockHint = ""
        row.interrupted = interrupted || start == nil
        current = nil
        start = nil
        active = nil
        if scanServices != nil || parking.enabled {
            scanServices = nil
            if running, !background { setScanPolicy() }
        }
        visit.rows.append(row)
        if visit.rows.count > 32 { visit.rows.removeFirst() }
        candidates = seen
        status = row.road?.liveSummary(row) ?? row.summary(visit.target)
        showActivity((row.interrupted ? "已中断 · " : "已记录 · ") + row.trial.rawValue)
        persist()
    }

    func comingBack() {
        guard running, active == .screen, start != nil, returnTime == nil else { return }
        entryCoordinator.invalidate()
        returnTime = Date()
        showActivity("已返回 · 前台复核中", validFor: 6)
        if let start, let returnTime { current?.road?.foregroundAt = returnTime.timeIntervalSince(start) }
        checkConnection("返回")
        motionSummary()
        if current?.paired == true { parking.stopWalk() }
        pulseTask?.cancel()
        snapshot("即将回到前台")
    }

    func phase(_ phase: ScenePhase) {
        if phase == .active {
            parking.refresh()
            ownerAccess.validateCurrent()
            if !preparing && active == nil && CMPedometer.authorizationStatus() == .authorized { motionHint = "运动已授权" }
        }
        if phase == .background && !background {
            if preparing { cancelPreparation(); status = "准备时进入后台，请重新开始" }
            background = true
            guard running else { return }
            if engine != nil { note("持续观察进入后台"); persist(); return }
            if active == .screen {
                if returnTime != nil { finish(interrupted: true); return }
                ticker?.cancel()
                let t = Date()
                current?.secondsBefore = min(6, max(0, Int(t.timeIntervalSince(preflight ?? t))))
                start = t
                checkConnection("进入后台")
                trackExecution()
                if let guideHint {
                    showActivity(guideHint.replacingOccurrences(of: "解锁", with: "解锁手机"), guideStart: t)
                } else {
                    showActivity("后台广播检测中", validFor: TimeInterval(Capture.lockLimit))
                }
                snapshot("进入后台")
            } else if active != nil { finish(interrupted: true) }
        } else if phase == .active {
            let returned = background
            background = false
            guard running else { return }
            if engine != nil {
                if returned { note("持续观察返回前台") }
                healthCheck()
                return
            }
            if returned && active == .screen {
                comingBack()
                lockHint = "已结束后台计时，保持亮屏 6 秒后分享"
                ticker = Task { [weak self] in
                    do { try await Task.sleep(nanoseconds: 6_000_000_000) } catch { return }
                    guard let self, self.active == .screen else { return }
                    self.snapshot("前台复核")
                    self.finish()
                    if self.manager?.isScanning == false { self.setScanPolicy() }
                }
                return
            }
            if let manager, manager.state == .poweredOn, !manager.isScanning {
                centralManagerDidUpdateState(manager)
            }
        }
    }

    private func startActivity() {
        if let activity, activity.activityState == .ended || activity.activityState == .dismissed {
            self.activity = nil
        }
        if activity?.activityState == .stale {
            showActivity("R7 · 准备观察", validFor: 240)
        }
        guard activity == nil else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            activityStatus = "实时活动未授权"; note(activityStatus); return
        }
        do {
            let state = KeyPresenceAttributes.ContentState(status: "R7 · 被动观察")
            activity = try Activity.request(attributes: KeyPresenceAttributes(mode: "R7"),
                content: ActivityContent(state: state, staleDate: PresenceDisplay.deadline(from: Date())), pushType: nil)
            activityStatus = "已请求实时活动，锁屏显示需目视确认"
        } catch { activityStatus = "实时活动错误码 \((error as NSError).code)" }
        note(activityStatus)
    }

    var guideHint: String?

    private func showActivity(_ text: String, validFor: TimeInterval = 100, guideStart: Date? = nil,
                              observedAt: Date = Date()) {
        let expiry = PresenceDisplay.deadline(from: observedAt, validFor: validFor, guideStart: guideStart)
        let state = KeyPresenceAttributes.ContentState(status: text, guideStart: guideStart)
        Task { [activity] in
            await activity?.update(ActivityContent(state: state, staleDate: expiry))
        }
    }

    private func endActivity() {
        Task { [activity] in await activity?.end(nil, dismissalPolicy: .immediate) }
        activity = nil
        activityStatus = "实时活动已停止"
    }
}
