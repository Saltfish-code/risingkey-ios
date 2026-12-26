import UIKit
import SwiftUI
import CoreBluetooth
import ActivityKit

@MainActor
final class R7Session: NSObject, ObservableObject, @preconcurrency CBCentralManagerDelegate {
    @Published var mode = KeyMode.connected
    @Published var visit = Visit()
    @Published var running = false
    @Published var status = "请先在飞凡汽车中查看蓝牙钥匙状态"
    @Published var activityStatus = "未启动"
    @Published var active: Trial?
    @Published var remaining = 0
    @Published var candidates: [UUID: String] = [:]
    @Published var saved = UserDefaults.standard.string(forKey: "r7LastReport") ?? ""
    @Published var label = "未选目标"
    @Published var environment = "未记录"
    @Published var pocket = false
    private var manager: CBCentralManager?
    private var activity: Activity<KeyPresenceAttributes>?
    private var current: Capture?
    private var start: Date?
    private var ticker: Task<Void, Never>?
    private var seen: [UUID: String] = [:]
    private var lastRefresh = Date.distantPast
    private var log: [String] = []
    private var began = Date()
    private var background = false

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
        manager.scanForPeripherals(withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: !lowTraffic])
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
            showActivity(engine.zone, validFor: 15)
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
        var output = ["飞凡 R7 2024 · 0.7 · iOS " + UIDevice.current.systemVersion,
                      began.formatted() + " · 官方状态由用户标记",
                      visit.comparison, "逐秒首个有效 RSSI，– 为缺失"]
        for mode in KeyMode.allCases where visit.rows.contains(where: { $0.mode == mode }) {
            output.append(mode.rawValue + " · " + visit.quality(mode) + " · " + visit.replay(mode))
        }
        for row in visit.rows {
            output.append(row.summary(visit.target))
            let line = row.series(visit.target)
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
        guard monitored || !visit.rows.isEmpty else { return }
        saved = report
        UserDefaults.standard.set(saved, forKey: "r7LastReport")
    }

    func reset() {
        stop()
        forgetWatch()
        monitored = false
        visit = Visit()
        label = "未选目标"
        seen = [:]
        candidates = [:]
        log = []
        saved = ""
        mode = .connected
        began = Date()
        UserDefaults.standard.removeObject(forKey: "r7LastReport")
    }

    func select(_ id: UUID?) {
        visit.target = id
        label = id.flatMap { seen[$0] } ?? "未选目标"
        note(id == nil ? "取消目标" : "已按本次设备标识重新整理所有时段")
        persist()
    }

    func skipB() {
        visit.skipped = true
        note("没有安全的临时断开选项，跳过 B")
        persist()
    }

    func scan() {
        guard !running else { return }
        if visit.rows.isEmpty { began = Date() }
        running = true
        status = "等待蓝牙授权"
        if manager == nil { manager = CBCentralManager(delegate: self, queue: .main) }
        else if let manager { centralManagerDidUpdateState(manager) }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard running, !suspended else { return }
        if central.state == .poweredOn {
            if !central.isScanning {
                setScanPolicy()
            }
            status = "正在被动观察 · 不连接、不发车控报文"
            startActivity()
        } else {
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
        running = false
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
        if let name, !name.isEmpty, (seen.count < 250 || seen[id] != nil) {
            seen[id] = name
            if !background && now.timeIntervalSince(lastRefresh) >= 1 {
                lastRefresh = now
                candidates = seen
            }
        }
        guard let start, let active, background == (active == .screen) else { return }
        current?.add(id, name: name, rssi: RSSI.intValue, elapsed: now.timeIntervalSince(start))
    }

    func begin(_ trial: Trial) {
        guard engine == nil, active == nil, ready, !background else { return }
        if mode == .disconnected { visit.skipped = false }
        current = Capture(mode: mode, trial: trial)
        active = trial
        note("\(mode.rawValue) \(trial.rawValue) · \(environment) · " + (pocket ? "口袋" : "手持"))
        if trial == .screen {
            remaining = 0
            status = "现在锁屏走远再返回，至少 30 秒，最多记录 90 秒"
            showActivity("待锁屏 · 往返 45 秒")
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
        ticker?.cancel()
        guard var row = current else { return }
        let duration = row.trial == .screen ? 90 : 20
        row.seconds = min(duration, max(0, Int(Date().timeIntervalSince(start ?? Date()))))
        row.interrupted = interrupted || start == nil
        current = nil
        start = nil
        active = nil
        visit.rows.append(row)
        if visit.rows.count > 32 { visit.rows.removeFirst() }
        candidates = seen
        status = row.summary(visit.target)
        showActivity("已记录 · " + row.trial.rawValue)
        persist()
    }

    func phase(_ phase: ScenePhase) {
        if phase == .background && !background {
            background = true
            guard running else { return }
            if engine != nil { note("持续观察进入后台"); persist(); return }
            if active == .screen {
                start = Date()
                showActivity(mode.rawValue + " · 后台观察中")
                note("进入后台")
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
            if returned && active == .screen { finish() }
            if let manager, manager.state == .poweredOn, !manager.isScanning {
                centralManagerDidUpdateState(manager)
            }
        }
    }

    private func startActivity() {
        guard activity == nil else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            activityStatus = "实时活动未授权"; note(activityStatus); return
        }
        do {
            let state = KeyPresenceAttributes.ContentState(status: "R7 · 被动观察")
            activity = try Activity.request(attributes: KeyPresenceAttributes(mode: "R7"),
                content: ActivityContent(state: state, staleDate: nil), pushType: nil)
            activityStatus = "已请求实时活动，锁屏显示需目视确认"
        } catch { activityStatus = "实时活动错误码 \((error as NSError).code)" }
        note(activityStatus)
    }

    private func showActivity(_ text: String, validFor: TimeInterval = 100) {
        let state = KeyPresenceAttributes.ContentState(status: text)
        Task { [activity] in
            await activity?.update(ActivityContent(state: state, staleDate: Date().addingTimeInterval(validFor)))
        }
    }

    private func endActivity() {
        Task { [activity] in await activity?.end(nil, dismissalPolicy: .immediate) }
        activity = nil
        activityStatus = "实时活动已停止"
    }
}
