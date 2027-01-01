import Foundation
import CoreFoundation

// MARK: - 从 DataCollection.swift 原样迁移的向导步骤与数据段模型
// 只依赖 Foundation，供离线测试与后续 Center/View 接线共用。

/// 一次采集里的单个数据段。文本只在本机生成和展示，不上传。
struct CollectedSection: Identifiable, Equatable, Codable {
    let id: String
    let title: String
    var text: String

    var charCount: Int { text.count }
}

enum DebugStepStatus: String, Codable, Equatable {
    case pending
    case running
    case success
    case warning
    case failed
    case skipped

    var label: String {
        switch self {
        case .pending: return "未开始"
        case .running: return "进行中"
        case .success: return "成功"
        case .warning: return "有提示"
        case .failed: return "失败"
        case .skipped: return "已跳过"
        }
    }

    /// 计入完成度的状态。
    var isCompleted: Bool {
        self == .success || self == .warning || self == .skipped
    }
}

struct DebugStepAttempt: Identifiable, Equatable, Codable {
    let id: UUID
    let at: Date
    let status: DebugStepStatus
    let summary: String
    let guidance: String?

    init(id: UUID = UUID(), at: Date, status: DebugStepStatus, summary: String, guidance: String?) {
        self.id = id
        self.at = at
        self.status = status
        self.summary = summary
        self.guidance = guidance
    }
}

struct DebugStepRecord: Identifiable, Equatable, Codable {
    let id: String
    let title: String
    let purpose: String
    let nextHint: String?
    var status: DebugStepStatus
    var summary: String
    var guidance: String?
    var attempts: [DebugStepAttempt]
    var updatedAt: Date?
}

enum DebugStepID {
    static let session = "session"
    static let vehicles = "vehicles"
    static let entire = "entire"
    static let driver = "driver"
    static let sceneList = "sceneList"
    static let sceneDetails = "sceneDetails"
    static let localLogs = "localLogs"
    static let probe = "probe"
    static let export = "export"
    static let ordered: [String] = [session, vehicles, entire, driver, sceneList, sceneDetails, localLogs, probe, export]
}

// MARK: - 时间格式

enum DebugTimeFormat {
    static func timestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}

// MARK: - 历史快照 / 错误 / 标记 / 轮次 / 持久化

struct DebugSectionSnapshot: Identifiable, Equatable, Codable {
    let id: UUID
    let sectionID: String
    let title: String
    let text: String
    let collectedAt: Date
    let roundID: String
    let isPlaceholder: Bool

    init(id: UUID = UUID(), sectionID: String, title: String, text: String, collectedAt: Date, roundID: String, isPlaceholder: Bool) {
        self.id = id
        self.sectionID = sectionID
        self.title = title
        self.text = text
        self.collectedAt = collectedAt
        self.roundID = roundID
        self.isPlaceholder = isPlaceholder
    }
}

struct DebugSectionError: Identifiable, Equatable, Codable {
    let id: UUID
    let sectionID: String
    let title: String
    let message: String
    let at: Date
    let roundID: String

    init(id: UUID = UUID(), sectionID: String, title: String, message: String, at: Date, roundID: String) {
        self.id = id
        self.sectionID = sectionID
        self.title = title
        self.message = message
        self.at = at
        self.roundID = roundID
    }
}

struct DebugEventMarker: Identifiable, Equatable, Codable {
    enum Kind: String, Codable, CaseIterable {
        case approach
        case arriveDoor
        case leaveCar
        case returnBack
        case resultSuccess
        case resultFail

        var label: String {
            switch self {
            case .approach: return "接近"
            case .arriveDoor: return "到门"
            case .leaveCar: return "离车"
            case .returnBack: return "折返"
            case .resultSuccess: return "实际成功"
            case .resultFail: return "实际失败"
            }
        }
    }

    let id: UUID
    let kind: Kind
    let at: Date
    let offsetSeconds: TimeInterval
    let note: String?

    init(id: UUID = UUID(), kind: Kind, at: Date, roundStartedAt: Date, note: String? = nil) {
        self.id = id
        self.kind = kind
        self.at = at
        self.offsetSeconds = max(0, at.timeIntervalSince(roundStartedAt))
        self.note = note
    }
}

enum DebugLocalRawStatus: Equatable {
    case ok
    case missing
    case readFailed(String)

    var label: String {
        switch self {
        case .ok: return "正常"
        case .missing: return "缺失"
        case .readFailed(let message): return "读取失败（\(message)）"
        }
    }
}

struct DebugLocalEvidence: Equatable, Codable {
    var eventCount: Int
    var lastEventAt: Date?
    var retryPlanCount: Int
    var parkingCycleCount: Int
    /// 实际后台事件时间列表（来自 runtimeLog.events，排除重试计划）；用于按用户标记时间段计数。
    var eventTimes: [Date]?

    init(eventCount: Int = 0, lastEventAt: Date? = nil, retryPlanCount: Int = 0, parkingCycleCount: Int = 0, eventTimes: [Date]? = nil) {
        self.eventCount = eventCount
        self.lastEventAt = lastEventAt
        self.retryPlanCount = retryPlanCount
        self.parkingCycleCount = parkingCycleCount
        self.eventTimes = eventTimes
    }
}

struct DebugRound: Identifiable, Equatable, Codable {
    var id: String
    /// 内部隔离键：完整 VIN 或 "unselected" / "legacy"。
    var vehicleKey: String
    var startedAt: Date
    var endedAt: Date?
    var steps: [DebugStepRecord]
    /// 仅当前成功段（失败不覆盖成功文本；占位段由 isPlaceholder 识别，见 DebugSectionQuality）。
    var sections: [CollectedSection]
    /// 成功历史（每段保留最近 N 次，含 A/B）。
    var snapshots: [DebugSectionSnapshot]
    /// 最近错误（每段保留最近 N 条，成功也不清空历史错误）。
    var errors: [DebugSectionError]
    var markers: [DebugEventMarker]
    var snapshotLine: String
    var lastCollectedAt: Date?
    var localEvidence: DebugLocalEvidence? = nil

    var vehicleLabel: String {
        if vehicleKey.count == 17 {
            return "VIN 尾号 \(vehicleKey.suffix(4))"
        }
        if vehicleKey == "legacy" {
            return "旧版记录"
        }
        return "未选择车辆"
    }

    var isLegacy: Bool { vehicleKey == "legacy" }
}

/// 与旧 RisingKeyDebugSession.json 字段兼容。
struct DebugLegacyJournal: Equatable, Codable {
    var steps: [DebugStepRecord]
    var sections: [CollectedSection]
    var snapshotLine: String
    var lastCollectedAt: Date?
}

struct DebugPersistedState: Equatable, Codable {
    var version: Int
    var rounds: [DebugRound]
    var activeRoundIDByVehicle: [String: String]

    static let currentVersion = 1
    static let empty = DebugPersistedState(version: 1, rounds: [], activeRoundIDByVehicle: [:])
}

// MARK: - 历史策略

enum DebugHistoryPolicy {
    static let maxSnapshotsPerSection = 8
    static let maxErrorsPerSection = 5

    /// append；同一 sectionID 超过 limit 时删除该 section 最早的；不改变其它 section 顺序。
    static func appendSnapshot(_ snapshot: DebugSectionSnapshot, to existing: [DebugSectionSnapshot], limit: Int = maxSnapshotsPerSection) -> [DebugSectionSnapshot] {
        var out = existing
        out.append(snapshot)
        let sameSection = out.enumerated().filter { $0.element.sectionID == snapshot.sectionID }
        let overflow = sameSection.count - max(1, limit)
        if overflow > 0 {
            let dropIDs = Set(sameSection.prefix(overflow).map { $0.element.id })
            out.removeAll { dropIDs.contains($0.id) }
        }
        return out
    }

    /// append；同一 sectionID 超过 limit 时删除该 section 最早的。
    static func appendError(_ error: DebugSectionError, to existing: [DebugSectionError], limit: Int = maxErrorsPerSection) -> [DebugSectionError] {
        var out = existing
        out.append(error)
        let sameSection = out.enumerated().filter { $0.element.sectionID == error.sectionID }
        let overflow = sameSection.count - max(1, limit)
        if overflow > 0 {
            let dropIDs = Set(sameSection.prefix(overflow).map { $0.element.id })
            out.removeAll { dropIDs.contains($0.id) }
        }
        return out
    }

    /// 取 collectedAt 最大的匹配快照；includePlaceholder=false 时跳过 isPlaceholder。
    static func latestSnapshot(for sectionID: String, in snapshots: [DebugSectionSnapshot], includePlaceholder: Bool = false) -> DebugSectionSnapshot? {
        snapshots
            .filter { $0.sectionID == sectionID && (includePlaceholder || !$0.isPlaceholder) }
            .max { $0.collectedAt < $1.collectedAt }
    }

    static func latestError(for sectionID: String, in errors: [DebugSectionError]) -> DebugSectionError? {
        errors
            .filter { $0.sectionID == sectionID }
            .max { $0.at < $1.at }
    }

    /// 按 collectedAt 升序。
    static func snapshots(for sectionID: String, in snapshots: [DebugSectionSnapshot]) -> [DebugSectionSnapshot] {
        snapshots
            .filter { $0.sectionID == sectionID }
            .sorted { $0.collectedAt < $1.collectedAt }
    }
}

// MARK: - 向导策略

enum DebugWizardPolicy {
    /// [session, vehicles, entire, driver, sceneList, localLogs] + (hasUsableSceneList ? [sceneDetails] : [])；
    /// sceneDetails 放在 sceneList 后、localLogs 前；不包含 probe、export。
    static func requiredStepIDs(hasUsableSceneList: Bool) -> [String] {
        var ids = [DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver, DebugStepID.sceneList]
        if hasUsableSceneList { ids.append(DebugStepID.sceneDetails) }
        ids.append(DebugStepID.localLogs)
        return ids
    }

    /// required 中 status 为 success/warning/skipped 的数量。
    static func completedCount(round: DebugRound, hasUsableSceneList: Bool) -> Int {
        requiredStepIDs(hasUsableSceneList: hasUsableSceneList).filter { id in
            guard let step = round.steps.first(where: { $0.id == id }) else { return false }
            return step.status.isCompleted
        }.count
    }

    static func totalActionableCount(hasUsableSceneList: Bool) -> Int {
        requiredStepIDs(hasUsableSceneList: hasUsableSceneList).count
    }

    /// session/vehicles/entire/driver/sceneList/localLogs/probe/export 始终 true；sceneDetails 仅 hasUsableSceneList；未知 false。
    static func isStepUnlocked(_ id: String, steps: [DebugStepRecord], hasUsableSceneList: Bool) -> Bool {
        switch id {
        case DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver,
             DebugStepID.sceneList, DebugStepID.localLogs, DebugStepID.probe, DebugStepID.export:
            return true
        case DebugStepID.sceneDetails:
            return hasUsableSceneList
        default:
            return false
        }
    }

    /// required 顺序中第一个 status 不是 success/warning/skipped 的步骤 id；没有返回 nil。
    static func currentStepID(round: DebugRound, hasUsableSceneList: Bool) -> String? {
        for id in requiredStepIDs(hasUsableSceneList: hasUsableSceneList) {
            let step = round.steps.first(where: { $0.id == id })
            let status = step?.status ?? .pending
            if !status.isCompleted { return id }
        }
        return nil
    }

    /// 把 running 改为 pending，并说明保留了多少个数据段。
    static func restoreInterruptedSteps(_ steps: [DebugStepRecord], preservedSections: Int) -> [DebugStepRecord] {
        steps.map { step in
            guard step.status == .running else { return step }
            var restored = step
            restored.status = .pending
            restored.summary = "上次执行中断，已保留 \(preservedSections) 个数据段；请重试本步。"
            restored.guidance = "重试时会刷新并保留此前成功的数据快照。"
            return restored
        }
    }

    /// 旧版单份日志迁移为 legacy 轮次，保留旧 steps/sections。
    static func migrateLegacy(_ legacy: DebugLegacyJournal, now: Date = Date(), stepsIfEmpty: [DebugStepRecord] = []) -> DebugRound {
        let roundID = "legacy-\(Int(now.timeIntervalSince1970))"
        let baseSteps = legacy.steps.isEmpty ? stepsIfEmpty : legacy.steps
        let steps = restoreInterruptedSteps(baseSteps, preservedSections: legacy.sections.count)
        let stamp = legacy.lastCollectedAt ?? now
        let snapshots = legacy.sections.map { section in
            DebugSectionSnapshot(
                sectionID: section.id,
                title: section.title,
                text: section.text,
                collectedAt: stamp,
                roundID: roundID,
                isPlaceholder: DebugSectionQuality.isPlaceholder(sectionID: section.id, text: section.text)
            )
        }
        return DebugRound(
            id: roundID,
            vehicleKey: "legacy",
            startedAt: legacy.lastCollectedAt ?? now,
            endedAt: nil,
            steps: steps,
            sections: legacy.sections,
            snapshots: snapshots,
            errors: [],
            markers: [],
            snapshotLine: legacy.snapshotLine,
            lastCollectedAt: legacy.lastCollectedAt
        )
    }

    /// 替换同 id 或 append；按 startedAt 倒序保留最近 maxRounds。
    static func archiveRound(_ round: DebugRound, into rounds: [DebugRound], maxRounds: Int = 20) -> [DebugRound] {
        var out = rounds
        if let index = out.firstIndex(where: { $0.id == round.id }) {
            out[index] = round
        } else {
            out.append(round)
        }
        out.sort { lhs, rhs in
            if lhs.startedAt != rhs.startedAt { return lhs.startedAt > rhs.startedAt }
            return lhs.id > rhs.id
        }
        if maxRounds >= 0 && out.count > maxRounds {
            out = Array(out.prefix(maxRounds))
        }
        return out
    }
}

// MARK: - 占位段识别

enum DebugSectionQuality {
    static func isPlaceholder(sectionID: String, text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch sectionID {
        case "probe":
            return trimmed.hasPrefix("暂无探测记录")
        case "rawdiag":
            return trimmed.hasPrefix("暂无原始诊断文件") || trimmed.hasPrefix("原始诊断文件读取失败")
        case "parking":
            return trimmed.hasPrefix("暂无停车周期记录")
        case "background":
            return trimmed.contains("暂无后台事件") || trimmed.contains("暂无后台运行记录")
        case "field":
            return trimmed.contains("暂无现场摘要") && trimmed.contains("暂无系统日志")
        case "login":
            return trimmed == "暂无登录诊断"
        default:
            return false
        }
    }
}

// MARK: - 车况字段质量（依赖 CarModels.swift）

enum DebugSnapshotQuality {
    /// 缺失字段中文名列表。空数组表示关键字段齐全。
    static func missingFields(_ snapshot: CarSnapshot) -> [String] {
        var missing: [String] = []
        if snapshot.battery?.soc == nil { missing.append("SOC") }
        if snapshot.battery?.rangeKm == nil { missing.append("续航") }
        if snapshot.security?.locked == nil { missing.append("门锁") }
        if snapshot.climate?.power == nil && snapshot.climate?.targetC == nil { missing.append("空调") }
        if snapshot.telemetry?.odometerKm == nil { missing.append("里程") }
        if snapshot.vehicle.online == nil { missing.append("在线状态") }
        if snapshot.vehicle.lastSyncAt == nil { missing.append("同步时间") }
        let tireValues = [snapshot.tires?.fl?.bar, snapshot.tires?.fr?.bar, snapshot.tires?.rl?.bar, snapshot.tires?.rr?.bar].compactMap { $0 }
        if tireValues.isEmpty { missing.append("胎压") }
        if snapshot.telemetry?.voltage12v == nil { missing.append("12V 电压") }
        if snapshot.battery?.charging == nil && snapshot.battery?.chargeStatusCode == nil { missing.append("充电状态") }
        let locationValid: Bool = {
            guard let location = snapshot.location else { return false }
            return CarCoordinate.isValid(latitude: location.lat, longitude: location.lng)
        }()
        if !locationValid { missing.append("位置") }
        return missing
    }

    /// lastSyncAt nil → (false, nil)；age > threshold 或 age < -300（明显未来）→ stale；age=max(0, now-last)。
    static func staleness(lastSyncAt: Date?, now: Date, threshold: TimeInterval = 30 * 60) -> (isStale: Bool, ageSeconds: TimeInterval?) {
        guard let lastSyncAt else { return (false, nil) }
        let rawAge = now.timeIntervalSince(lastSyncAt)
        let isStale = rawAge > threshold || rawAge < -300
        return (isStale, max(0, rawAge))
    }

    /// 纯 Foundation 版 JSON 有效内容判断：非空对象且至少一个值不是 NSNull；非空数组算有效；其它 false。
    static func hasMeaningfulContent(jsonObject: Any?) -> Bool {
        if let dict = jsonObject as? [String: Any] {
            if dict.isEmpty { return false }
            return dict.values.contains { !($0 is NSNull) }
        }
        if let array = jsonObject as? [Any] {
            return !array.isEmpty
        }
        return false
    }
}

// MARK: - D06 导出缓存策略

enum DebugExportCachePolicy {
    static func canReuse(prepared: DebugPreparedExport?, roundID: String, revision: Int, localFingerprint: String) -> Bool {
        guard let prepared else { return false }
        return prepared.roundID == roundID && prepared.revision == revision && prepared.localFingerprint == localFingerprint
    }
}

// MARK: - D08 任务门

struct DebugRunGate: Equatable {
    private(set) var runningStepID: String?
    private(set) var activeToken: UUID?

    mutating func begin(stepID: String, token: UUID) -> Bool {
        guard runningStepID == nil else { return false }
        runningStepID = stepID
        activeToken = token
        return true
    }

    mutating func finish(token: UUID) -> Bool {
        guard activeToken == token else { return false }
        runningStepID = nil
        activeToken = nil
        return true
    }

    mutating func reset() {
        runningStepID = nil
        activeToken = nil
    }
}

// MARK: - 导出准备（D01/D02/D04：清单、不可变文本、结果分类、最新事件解析）

enum DebugResultState: String, Equatable {
    case collected
    case missing
    case stale
    case failed
    case unverified
    case optionalSkipped

    var label: String {
        switch self {
        case .collected: return "本轮已采"
        case .missing: return "缺失"
        case .stale: return "过期"
        case .failed: return "读取失败"
        case .unverified: return "未核实"
        case .optionalSkipped: return "可选跳过"
        }
    }
}

struct DebugResultItem: Identifiable, Equatable {
    let id: String
    let title: String
    let state: DebugResultState
    let detail: String
    let at: Date?
}

struct DebugPreparedExport: Identifiable, Equatable {
    let id: UUID
    let roundID: String
    let preparedAt: Date
    let endedAt: Date
    let revision: Int
    let manifest: String
    let text: String
    let fileURL: URL?
    let fileSaved: Bool
    let fileError: String?
    let complete: Bool
    let missingNotes: [String]
    let resultItems: [DebugResultItem]
    let localFingerprint: String
}

struct DebugExportInput {
    var round: DebugRound
    var archivedRounds: [DebugRound] = []
    var preparedAt: Date
    var endedAt: Date
    var runningStepID: String? = nil
    var hasUsableSceneList: Bool = false
    var localRawStatus: DebugLocalRawStatus = .missing
    var latestEventAt: Date? = nil
    var storageWarning: String? = nil
    /// 仅当有探测记录时传入。
    var liveProbeSection: CollectedSection? = nil
    var probeCount: Int = 0
    var revision: Int = 0
    var fileURL: URL? = nil
    var fileSaved: Bool = false
    var fileError: String? = nil
    var localEvidence: DebugLocalEvidence? = nil
    var localFingerprint: String = ""
}

struct DebugEventCoverage: Equatable {
    let verified: Bool
    let detail: String
}

enum DebugPrivacyScrub {
    static func scrubText(sectionID: String, text: String) -> String {
        guard sectionID.hasPrefix("cloud-") else { return text }
        return scrubJSONText(text)
    }

    static func scrubJSONText(_ text: String) -> String {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              (object is NSDictionary || object is NSArray) else {
            return text
        }
        let scrubbed = scrubValue(object)
        guard JSONSerialization.isValidJSONObject(scrubbed),
              let out = try? JSONSerialization.data(withJSONObject: scrubbed, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
              let string = String(data: out, encoding: .utf8) else {
            return text
        }
        return string
    }

    static func scrubSection(_ section: CollectedSection) -> CollectedSection {
        let scrubbed = scrubText(sectionID: section.id, text: section.text)
        guard scrubbed != section.text else { return section }
        return CollectedSection(id: section.id, title: section.title, text: scrubbed)
    }

    static func scrubSnapshot(_ snapshot: DebugSectionSnapshot) -> DebugSectionSnapshot {
        let scrubbed = scrubText(sectionID: snapshot.sectionID, text: snapshot.text)
        guard scrubbed != snapshot.text else { return snapshot }
        return DebugSectionSnapshot(
            id: snapshot.id,
            sectionID: snapshot.sectionID,
            title: snapshot.title,
            text: scrubbed,
            collectedAt: snapshot.collectedAt,
            roundID: snapshot.roundID,
            isPlaceholder: snapshot.isPlaceholder
        )
    }

    static func scrubRound(_ round: DebugRound) -> DebugRound {
        var copy = round
        copy.sections = round.sections.map(scrubSection)
        copy.snapshots = round.snapshots.map(scrubSnapshot)
        return copy
    }

    private static func scrubValue(_ value: Any) -> Any {
        if let dict = value as? NSDictionary {
            let out = NSMutableDictionary(capacity: dict.count)
            for case let (rawKey as String, rawValue) in dict {
                out[rawKey] = scrubValueForKey(rawKey, rawValue)
            }
            return out
        }
        if let array = value as? NSArray {
            return array.map { scrubValue($0) }
        }
        return value
    }

    private static func scrubValueForKey(_ key: String, _ value: Any) -> Any {
        let lower = key.lowercased()
        if let dict = value as? NSDictionary {
            let out = NSMutableDictionary(capacity: dict.count)
            for case let (rawKey as String, rawValue) in dict {
                out[rawKey] = scrubValueForKey(rawKey, rawValue)
            }
            return out
        }
        if let array = value as? NSArray {
            return array.map { scrubValue($0) }
        }

        if lower == "latitude" || lower == "longitude" {
            if let number = numericValue(value) {
                let rounded = (number * 100).rounded() / 100
                return NSNumber(value: rounded)
            }
            return value
        }

        if isVINKey(lower) {
            if let string = value as? String { return maskVIN(string) }
            if let number = value as? NSNumber { return maskVIN(number.stringValue) }
            return value
        }
        if isPlateKey(lower) {
            if let string = value as? String { return maskPlate(string) }
            return value
        }
        if isPhoneKey(lower) {
            if let string = value as? String { return maskPhone(string) }
            if let number = value as? NSNumber { return maskPhone(number.stringValue) }
            return value
        }
        if isIDCardKey(lower) {
            if let string = value as? String { return maskKeepLast4(string) }
            if let number = value as? NSNumber { return maskKeepLast4(number.stringValue) }
            return value
        }
        if lower == "enginecode" {
            if let string = value as? String { return maskKeepLast4(string) }
            if let number = value as? NSNumber { return maskKeepLast4(number.stringValue) }
            return value
        }
        if isOpaqueIDKey(lower) {
            if let string = value as? String {
                return string.isEmpty ? "" : "***"
            }
            if let number = value as? NSNumber {
                return "***"
            }
            return value
        }

        return value
    }

    private static func numericValue(_ value: Any) -> Double? {
        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() { return nil }
            return number.doubleValue
        }
        return nil
    }

    private static func isVINKey(_ lower: String) -> Bool { lower == "vin" }
    private static func isPlateKey(_ lower: String) -> Bool { lower == "licenseplate" || lower == "plate" }
    private static func isPhoneKey(_ lower: String) -> Bool {
        ["ownerphone", "phone", "mobile", "ownermobile", "tenantphone"].contains(lower)
    }
    private static func isIDCardKey(_ lower: String) -> Bool {
        ["owneridcard", "idcard", "idno", "owneridno"].contains(lower)
    }
    private static func isOpaqueIDKey(_ lower: String) -> Bool {
        ["authuserid", "grantid", "icmid", "userid"].contains(lower)
    }

    private static func maskVIN(_ raw: String) -> String {
        if raw.count <= 4 { return String(repeating: "*", count: raw.count) }
        let suffix = String(raw.suffix(4))
        return String(repeating: "*", count: raw.count - 4) + suffix
    }

    private static func maskPlate(_ raw: String) -> String {
        if raw.isEmpty { return "" }
        if raw.count > 4 {
            let prefix = String(raw.prefix(2))
            let suffix = String(raw.suffix(2))
            return prefix + "***" + suffix
        }
        return "***"
    }

    private static func maskPhone(_ raw: String) -> String {
        if raw.isEmpty { return "" }
        let digits = raw.filter(\.isNumber)
        if raw.count == 11 && digits.count == 11 {
            return String(raw.prefix(3)) + "****" + String(raw.suffix(4))
        }
        return "***"
    }

    private static func maskKeepLast4(_ raw: String) -> String {
        if raw.isEmpty { return "" }
        if raw.count <= 4 { return String(repeating: "*", count: raw.count) }
        return String(repeating: "*", count: raw.count - 4) + String(raw.suffix(4))
    }
}

enum DebugExportBuilder {
    private static let stepOrder: [String] = [
        DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver,
        DebugStepID.sceneList, DebugStepID.sceneDetails, DebugStepID.localLogs, DebugStepID.probe
    ]

    private static let defaultStepTitles: [String: String] = [
        DebugStepID.session: "检查登录会话与车辆",
        DebugStepID.vehicles: "车辆列表 currentVehicle",
        DebugStepID.entire: "整车信息 getEntireCarInfo",
        DebugStepID.driver: "驾驶状态 getCarStatus",
        DebugStepID.sceneList: "场景列表 list/v2",
        DebugStepID.sceneDetails: "场景详情 detail/v2",
        DebugStepID.localLogs: "无感与本机日志",
        DebugStepID.probe: "车控字段探测（需人在车旁）"
    ]

    static func isPlaceholder(sectionID: String, text: String, evidence: DebugLocalEvidence?) -> Bool {
        if DebugSectionQuality.isPlaceholder(sectionID: sectionID, text: text) {
            return true
        }
        guard let evidence else { return false }
        if sectionID == "background" {
            return evidence.eventCount == 0
        }
        if sectionID == "parking" {
            return evidence.parkingCycleCount == 0
        }
        return false
    }

    static func eventCoverage(evidence: DebugLocalEvidence, markers: [DebugEventMarker], collectedAt: Date) -> DebugEventCoverage {
        let ts: (Date) -> String = { DebugTimeFormat.timestamp($0) }
        if evidence.eventCount <= 0 {
            if evidence.retryPlanCount > 0 {
                return DebugEventCoverage(verified: false, detail: "只有重试计划（\(evidence.retryPlanCount) 条），没有实际后台事件")
            }
            return DebugEventCoverage(verified: false, detail: "没有实际后台事件（0 条）")
        }
        guard let last = evidence.lastEventAt else {
            return DebugEventCoverage(verified: false, detail: "事件条数 \(evidence.eventCount) 但缺少最后事件时间")
        }
        let rangeText = "实际事件 \(evidence.eventCount) 条，最后事件 \(ts(last))，采集 \(ts(collectedAt))"
        if markers.isEmpty {
            return DebugEventCoverage(verified: false, detail: "未提供手动测试时间段；实际事件范围：\(rangeText)")
        }
        let markerDates = markers.map(\.at).sorted()
        guard let windowStart = markerDates.first, let windowEnd = markerDates.last else {
            return DebugEventCoverage(verified: false, detail: "未提供手动测试时间段；实际事件范围：\(rangeText)")
        }
        // 至少两个不同时间的有效标记才能构成测试时间段；单点不能推断覆盖。
        if windowEnd <= windowStart {
            return DebugEventCoverage(verified: false, detail: "手动标记至少需要开始与结束两个不同时间（当前仅一个时间点），未核实覆盖；\(rangeText)")
        }
        if collectedAt < windowEnd {
            return DebugEventCoverage(verified: false, detail: "采集时间 \(ts(collectedAt)) 早于手动测试结束 \(ts(windowEnd))，请重新采集第 7 步")
        }
        let times = evidence.eventTimes ?? []
        guard !times.isEmpty else {
            return DebugEventCoverage(verified: false, detail: "缺少事件时间列表，无法核对标记时间段；\(rangeText)")
        }
        let inWindow = times.filter { $0 >= windowStart && $0 <= windowEnd }
        guard !inWindow.isEmpty else {
            let outsideNote: String
            if last > windowEnd {
                outsideNote = "；窗外另有更新事件（最后事件 \(ts(last))）"
            } else if last < windowStart {
                outsideNote = "；最近事件早于标记开始（\(ts(last))）"
            } else {
                outsideNote = ""
            }
            return DebugEventCoverage(verified: false, detail: "标记期间内没有事件\(outsideNote)，不推断覆盖；\(rangeText)")
        }
        let latestOutside = times.filter { $0 > windowEnd }.max()
        let outsideText = latestOutside.map { "；窗外另有更新事件（最后事件 \(ts($0))）" } ?? ""
        // 只陈述标记期间内的实际事件数，不推断全程完整；窗口外新事件仍单独提示。
        return DebugEventCoverage(verified: true, detail: "标记期间有 \(inWindow.count) 条事件（窗口 \(ts(windowStart)) ～ \(ts(windowEnd))，采集 \(ts(collectedAt))）\(outsideText)；仅表示标记期间有记录，不推断全程完整")
    }

    static func errorResolution(for error: DebugSectionError, in round: DebugRound) -> Date? {
        let matches: (DebugSectionSnapshot) -> Bool = { snapshot in
            guard !snapshot.isPlaceholder else { return false }
            guard snapshot.collectedAt > error.at else { return false }
            if snapshot.sectionID == error.sectionID { return true }
            return error.sectionID == "cloud-scene-" && snapshot.sectionID.hasPrefix("cloud-scene-")
        }
        return round.snapshots.filter(matches).map(\.collectedAt).max()
    }

    static func unresolvedErrors(in round: DebugRound) -> [DebugSectionError] {
        round.errors.filter { errorResolution(for: $0, in: round) == nil }
    }

    static func resolvedErrors(in round: DebugRound) -> [DebugSectionError] {
        round.errors.filter { errorResolution(for: $0, in: round) != nil }
    }

    /// "+mm:ss"；超过 60 分钟用 "+hh:mm:ss"。
    static func formatOffset(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds.rounded(.down)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "+%02d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "+%02d:%02d", minutes, secs)
    }

    /// 解析文本中的 "yyyy-MM-dd HH:mm:ss" 与后台事件行 "MM-dd HH:mm:ss"，
    /// 返回最大且不晚于 reference+300s 的 Date；解析不到返回 nil。
    static func latestEventDate(in texts: [String], reference: Date, calendar: Calendar = .current) -> Date? {
        let filteredLines = texts
            .filter { !$0.isEmpty }
            .flatMap { $0.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) }
            .filter { line in
                !(line.contains("计划=") || line.contains("重试计划") || line.contains("计划:"))
            }
        let joined = filteredLines.joined(separator: "\n")
        guard !joined.isEmpty else { return nil }
        let pattern = "(?<!\\d)(\\d{4})-(\\d{2})-(\\d{2}) (\\d{2}):(\\d{2}):(\\d{2})|(?<![\\d-])(\\d{2})-(\\d{2}) (\\d{2}):(\\d{2}):(\\d{2})"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = joined as NSString
        let cutoff = reference.addingTimeInterval(300)
        let referenceYear = calendar.component(.year, from: reference)
        var best: Date?
        let matches = regex.matches(in: joined, range: NSRange(location: 0, length: ns.length))
        for match in matches {
            var year = referenceYear
            var month = 0
            var day = 0
            var hour = 0
            var minute = 0
            var second = 0
            let hasFullDate = match.range(at: 1).location != NSNotFound
            if hasFullDate {
                year = Int(ns.substring(with: match.range(at: 1))) ?? 0
                month = Int(ns.substring(with: match.range(at: 2))) ?? 0
                day = Int(ns.substring(with: match.range(at: 3))) ?? 0
                hour = Int(ns.substring(with: match.range(at: 4))) ?? 0
                minute = Int(ns.substring(with: match.range(at: 5))) ?? 0
                second = Int(ns.substring(with: match.range(at: 6))) ?? 0
            } else {
                month = Int(ns.substring(with: match.range(at: 7))) ?? 0
                day = Int(ns.substring(with: match.range(at: 8))) ?? 0
                hour = Int(ns.substring(with: match.range(at: 9))) ?? 0
                minute = Int(ns.substring(with: match.range(at: 10))) ?? 0
                second = Int(ns.substring(with: match.range(at: 11))) ?? 0
            }
            guard (1...12).contains(month), (1...31).contains(day),
                  (0...23).contains(hour), (0...59).contains(minute), (0...59).contains(second) else { continue }
            var comps = DateComponents()
            comps.year = year
            comps.month = month
            comps.day = day
            comps.hour = hour
            comps.minute = minute
            comps.second = second
            guard let first = calendar.date(from: comps) else { continue }
            var candidate = first
            if !hasFullDate && first > cutoff {
                comps.year = year - 1
                guard let previous = calendar.date(from: comps) else { continue }
                candidate = previous
            }
            guard candidate <= cutoff else { continue }
            if let current = best {
                if candidate > current { best = candidate }
            } else {
                best = candidate
            }
        }
        return best
    }

    private static func sectionIDMatches(stepID: String, sectionID: String) -> Bool {
        switch stepID {
        case DebugStepID.session:
            return sectionID == "session"
        case DebugStepID.vehicles:
            return sectionID == "cloud-vehicles"
        case DebugStepID.entire:
            return sectionID == "cloud-entire"
        case DebugStepID.driver:
            return sectionID == "cloud-driver"
        case DebugStepID.sceneList:
            return sectionID == "cloud-scenes"
        case DebugStepID.sceneDetails:
            return sectionID.hasPrefix("cloud-scene-")
        case DebugStepID.localLogs:
            return sectionID == "rawdiag" || sectionID == "localLogs"
        case DebugStepID.probe:
            return sectionID == "probe"
        default:
            return false
        }
    }

    /// 依次生成 8 项结果分类：session、vehicles、entire、driver、sceneList、sceneDetails、localLogs、probe。
    static func resultItems(round: DebugRound, runningStepID: String?, hasUsableSceneList: Bool, localRawStatus: DebugLocalRawStatus, probeCount: Int, localEvidence: DebugLocalEvidence? = nil, markers: [DebugEventMarker] = []) -> [DebugResultItem] {
        var items: [DebugResultItem] = []
        for stepID in stepOrder {
            let step = round.steps.first(where: { $0.id == stepID })
            let status = step?.status ?? .pending
            let summary = step?.summary ?? ""
            let title = step?.title ?? defaultStepTitles[stepID] ?? stepID
            let relatedSnapshots = round.snapshots.filter { !$0.isPlaceholder && sectionIDMatches(stepID: stepID, sectionID: $0.sectionID) }
            let lastSuccess = relatedSnapshots.map { $0.collectedAt }.max()
            let relatedErrors = round.errors.filter { sectionIDMatches(stepID: stepID, sectionID: $0.sectionID) }
            let latestError = relatedErrors.max { $0.at < $1.at }
            let successContext: String
            if let lastSuccess {
                successContext = "当前显示上次成功：\(DebugTimeFormat.timestamp(lastSuccess))"
            } else {
                successContext = "尚无成功记录"
            }
            let at = step?.updatedAt ?? latestError?.at ?? lastSuccess
            let failureText: String
            if summary.isEmpty {
                failureText = latestError?.message ?? "无错误详情"
            } else if let message = latestError?.message, !message.isEmpty, message != summary {
                failureText = "\(summary)（最近错误：\(message)）"
            } else {
                failureText = summary
            }

            var state: DebugResultState
            var detail: String

            if stepID == DebugStepID.probe {
                if status == .success {
                    state = .collected
                    detail = summary.isEmpty ? "已记录 \(probeCount) 条探测记录" : summary
                } else if status == .failed {
                    state = .failed
                    detail = "采集失败：\(failureText)；\(successContext)"
                } else if status == .skipped {
                    state = .optionalSkipped
                    detail = "可选跳过：未进行车控联调"
                } else if probeCount == 0 {
                    state = .optionalSkipped
                    detail = "可选跳过：\(summary.isEmpty ? "尚未产生探测记录" : summary)"
                } else {
                    state = .unverified
                    detail = "未核实：已记录 \(probeCount) 条探测记录\(summary.isEmpty ? "" : "；\(summary)")"
                }
            } else if stepID == DebugStepID.localLogs {
                if status == .failed {
                    state = .failed
                    detail = "采集失败：\(failureText)；\(successContext)"
                } else if let evidence = localEvidence {
                    let collectedAt = round.snapshots
                        .filter { $0.sectionID == "rawdiag" || $0.sectionID == "background" }
                        .map(\.collectedAt)
                        .max() ?? round.lastCollectedAt ?? round.endedAt ?? Date()
                    let cov = eventCoverage(evidence: evidence, markers: markers, collectedAt: collectedAt)
                    if !cov.verified {
                        state = .unverified
                        detail = "未核实：\(cov.detail)\(summary.isEmpty ? "" : "；\(summary)")"
                    } else {
                        switch localRawStatus {
                        case .missing:
                            state = .unverified
                            detail = "未核实：本机摘要已采，原始诊断文件缺失（RisingKeyRawDiag.log）\(summary.isEmpty ? "" : "；\(summary)")"
                        case .readFailed(let message):
                            state = .unverified
                            detail = "未核实：本机摘要已采，原始诊断文件读取失败：\(message)\(summary.isEmpty ? "" : "；\(summary)")"
                        case .ok:
                            switch status {
                            case .success, .warning:
                                state = .collected
                                detail = summary.isEmpty ? "本机摘要与原始诊断文件已采集" : summary
                            case .skipped:
                                state = .optionalSkipped
                                detail = "可选跳过：\(summary.isEmpty ? "已跳过" : summary)"
                            default:
                                state = .unverified
                                detail = "未核实：\(summary.isEmpty ? "尚未刷新本机日志（\(status.label)）" : summary)"
                            }
                        }
                    }
                } else {
                    switch localRawStatus {
                    case .missing:
                        state = .unverified
                        detail = "未核实：本机摘要已采，原始诊断文件缺失（RisingKeyRawDiag.log）\(summary.isEmpty ? "" : "；\(summary)")"
                    case .readFailed(let message):
                        state = .unverified
                        detail = "未核实：本机摘要已采，原始诊断文件读取失败：\(message)\(summary.isEmpty ? "" : "；\(summary)")"
                    case .ok:
                        switch status {
                        case .success, .warning:
                            state = .collected
                            detail = summary.isEmpty ? "本机摘要与原始诊断文件已采集" : summary
                        case .skipped:
                            state = .optionalSkipped
                            detail = "可选跳过：\(summary.isEmpty ? "已跳过" : summary)"
                        default:
                            state = .unverified
                            detail = "未核实：\(summary.isEmpty ? "尚未刷新本机日志（\(status.label)）" : summary)"
                        }
                    }
                }
            } else if stepID == DebugStepID.sceneDetails && !hasUsableSceneList && status != .success {
                state = .optionalSkipped
                detail = "可选跳过：没有有效场景列表"
            } else {
                switch status {
                case .success:
                    state = .collected
                    detail = summary.isEmpty ? "已采集" : summary
                case .warning:
                    switch stepID {
                    case DebugStepID.entire:
                        if summary.contains("过期") {
                            state = .stale
                            detail = "已过期：\(summary)"
                        } else {
                            state = .missing
                            detail = "缺失：\(summary)；\(successContext)"
                        }
                    case DebugStepID.driver:
                        state = .unverified
                        detail = "未核实：\(summary.isEmpty ? "返回空对象或字段不足" : summary)"
                    default:
                        state = .missing
                        detail = "缺失：\(summary)；\(successContext)"
                    }
                case .failed:
                    state = .failed
                    detail = "采集失败：\(failureText)；\(successContext)"
                case .skipped:
                    state = .optionalSkipped
                    detail = "可选跳过：\(summary.isEmpty ? "已跳过" : summary)"
                case .pending, .running:
                    state = .missing
                    detail = "缺失：尚未完成（\(status.label)）\(summary.isEmpty ? "" : "；\(summary)")；\(successContext)"
                }
            }

            items.append(DebugResultItem(id: stepID, title: title, state: state, detail: detail, at: at))
        }
        return items
    }

    static func makePrepared(_ input: DebugExportInput) -> DebugPreparedExport {
        let round = input.round
        let ts: (Date) -> String = { DebugTimeFormat.timestamp($0) }
        let requiredIDs = DebugWizardPolicy.requiredStepIDs(hasUsableSceneList: input.hasUsableSceneList)
        let placeholder: (CollectedSection) -> Bool = { section in
            isPlaceholder(sectionID: section.id, text: section.text, evidence: input.localEvidence)
        }
        let validSections = round.sections.filter { !placeholder($0) }
        let coverage: DebugEventCoverage? = input.localEvidence.map {
            eventCoverage(evidence: $0, markers: round.markers, collectedAt: input.endedAt)
        }

        // 1) 缺项
        var rawNotes: [String] = []
        for (offset, id) in requiredIDs.enumerated() {
            let step = round.steps.first(where: { $0.id == id })
            let title = step?.title ?? defaultStepTitles[id] ?? id
            let status = step?.status ?? .pending
            let summary = step?.summary ?? ""
            let number = (DebugStepID.ordered.firstIndex(of: id) ?? offset) + 1
            if id == input.runningStepID || status == .running {
                rawNotes.append("第 \(number) 步「\(title)」正在执行（尚未完成）")
            } else if status == .success {
                continue
            } else if status == .warning {
                rawNotes.append("第 \(number) 步「\(title)」有提示：\(summary)")
            } else {
                rawNotes.append("第 \(number) 步「\(title)」未完成（\(status.label)）")
            }
        }
        if let runningID = input.runningStepID, !requiredIDs.contains(runningID) {
            let step = round.steps.first(where: { $0.id == runningID })
            let title = step?.title ?? defaultStepTitles[runningID] ?? runningID
            rawNotes.append("步骤「\(title)」正在执行（尚未完成）")
        }
        for section in round.sections where placeholder(section) {
            rawNotes.append("数据段「\(section.title)」仅占位/未采集")
        }
        if validSections.isEmpty {
            rawNotes.append("本轮尚未采集任何有效数据段（仅向导记录）")
        }
        let unresolved = unresolvedErrors(in: round)
        if !unresolved.isEmpty {
            rawNotes.append("存在 \(unresolved.count) 条采集错误（未解决，见最近采集错误）")
        }
        if let coverage, !coverage.verified {
            rawNotes.append("事件覆盖未核实：\(coverage.detail)")
        }
        switch input.localRawStatus {
        case .ok:
            break
        case .missing:
            rawNotes.append("缺少原始诊断文件 RisingKeyRawDiag.log（其余本机摘要已保留）")
        case .readFailed(let message):
            rawNotes.append("原始诊断文件读取失败：\(message)（其余本机摘要已保留）")
        }
        var seenNotes = Set<String>()
        let notes = rawNotes.filter { seenNotes.insert($0).inserted }

        // 2) 完整性
        let complete = notes.isEmpty && input.runningStepID == nil && !round.steps.contains { $0.status == .running }

        // 3) 清单
        var m: [String] = []
        m.append("RisingKey 导出核实清单")
        m.append("轮次 ID：\(round.id)")
        m.append("车辆：\(round.vehicleLabel)")
        m.append("本轮开始：\(ts(round.startedAt))")
        m.append("固化结束时间：\(ts(input.endedAt))")
        m.append("导出准备时间：\(ts(input.preparedAt))")
        m.append("导出修订：r\(input.revision)")
        let completenessText: String
        if complete {
            completenessText = "完整（本轮所需数据均已成功采集且无错误）"
        } else if validSections.isEmpty {
            completenessText = "空历史（仅向导记录或占位段）· 部分包"
        } else {
            completenessText = "部分包（缺项 \(notes.count) 项，不显示为完整）"
        }
        m.append("完整性：\(completenessText)")
        m.append("")
        m.append("---------------- 缺项 ----------------")
        if notes.isEmpty {
            m.append("无")
        } else {
            for note in notes { m.append("- \(note)") }
        }

        m.append("---------------- 步骤结果 ----------------")
        if round.steps.isEmpty {
            m.append("- 无步骤记录")
        } else {
            for (index, step) in round.steps.enumerated() {
                let isRunning = step.id == input.runningStepID || step.status == .running
                let runningSuffix = isRunning ? "（正在执行，尚未完成）" : ""
                let resultSummary: String
                if step.id == DebugStepID.probe {
                    resultSummary = input.probeCount > 0 ? step.summary : "暂无探测记录（状态=\(step.status.label)）"
                } else {
                    resultSummary = step.summary
                }
                var line = "- [\(index + 1)] \(step.title) · 状态=\(step.status.label)\(runningSuffix) · 结果=\(resultSummary) · 更新时间=\(step.updatedAt.map(ts) ?? "未记录")"
                if step.id == DebugStepID.probe {
                    line += "（可选，不计入只读采集完成条件）"
                }
                m.append(line)
            }
        }

        m.append("---------------- 数据段采集时间 ----------------")
        if round.sections.isEmpty {
            m.append("- 无数据段")
        } else {
            for section in round.sections {
                let isPlaceholderSection = placeholder(section)
                let latest = DebugHistoryPolicy.latestSnapshot(for: section.id, in: round.snapshots, includePlaceholder: true)?.collectedAt
                let timeText = latest.map(ts) ?? "未记录"
                m.append("- \(section.title) [\(section.id)] · 采集时间=\(timeText) · 状态=\(isPlaceholderSection ? "仅占位（未采集）" : "正常") · 字数=\(section.charCount)")
            }
        }

        if let eventAt = input.latestEventAt {
            let relation = input.preparedAt >= eventAt ? "晚于" : "早于"
            let gap = Int(abs(input.preparedAt.timeIntervalSince(eventAt)))
            m.append("最新事件时间（事件源）：\(ts(eventAt))；准备时间\(relation)该事件（相差 \(gap) 秒）")
        } else {
            m.append("最新事件时间：无法确认（本机日志文本未解析到事件时间，无法确认是否覆盖最新后台事件）")
        }
        m.append("本机原始日志状态：\(input.localRawStatus.label)")

        if let evidence = input.localEvidence {
            m.append("---------------- 本机事件与停车证据 ----------------")
            let lastEvent = evidence.lastEventAt.map(ts) ?? "无"
            m.append("- 后台实际事件：\(evidence.eventCount) 条；最后事件时间=\(lastEvent)；重试计划=\(evidence.retryPlanCount) 条（不计入事件时间）；停车周期=\(evidence.parkingCycleCount) 个")
            let coverageText = coverage.map { ($0.verified ? "已核实" : "未核实") + "：\($0.detail)" } ?? "未核实：缺少覆盖核实结果"
            m.append("- 本次测试覆盖核实：\(coverageText)")
        }

        var snapshotSectionIDs: [String] = []
        for snapshot in round.snapshots where !snapshotSectionIDs.contains(snapshot.sectionID) {
            snapshotSectionIDs.append(snapshot.sectionID)
        }

        m.append("---------------- 历史成功快照 ----------------")
        if round.snapshots.isEmpty {
            m.append("无历史成功快照")
        } else {
            for sectionID in snapshotSectionIDs {
                let list = DebugHistoryPolicy.snapshots(for: sectionID, in: round.snapshots)
                m.append("- [\(sectionID)] 共 \(list.count) 条")
                for snapshot in list {
                    m.append("  - \(ts(snapshot.collectedAt)) · roundID=\(snapshot.roundID) · \(snapshot.text.count) 字 · placeholder=\(snapshot.isPlaceholder ? "是" : "否")")
                }
            }
        }

        m.append("---------------- 最近采集错误 ----------------")
        if round.errors.isEmpty {
            m.append("无采集错误")
        } else {
            let unresolvedList = round.errors.filter { errorResolution(for: $0, in: round) == nil }.sorted { $0.at < $1.at }
            let resolvedList = round.errors.filter { errorResolution(for: $0, in: round) != nil }.sorted { $0.at < $1.at }
            m.append("未解决错误（\(unresolvedList.count)）：")
            if unresolvedList.isEmpty {
                m.append("无")
            } else {
                for error in unresolvedList {
                    let related = round.snapshots.filter { snapshot in
                        guard !snapshot.isPlaceholder else { return false }
                        if snapshot.sectionID == error.sectionID { return true }
                        return snapshot.sectionID.hasPrefix("cloud-scene-") && error.sectionID.hasPrefix("cloud-scene-")
                    }
                    let lastOK = related.filter { $0.collectedAt <= error.at }.map { $0.collectedAt }.max()
                    let lastOKText = lastOK.map(ts) ?? "尚无成功记录"
                    m.append("- \(ts(error.at)) · \(error.title)（\(error.sectionID)）· \(error.message) · 上次成功=\(lastOKText)")
                }
            }
            m.append("已恢复错误（\(resolvedList.count)）——后续成功快照已覆盖：")
            if resolvedList.isEmpty {
                m.append("已恢复错误：无")
            } else {
                for error in resolvedList {
                    let resolvedAt = errorResolution(for: error, in: round)
                    let resolvedText = resolvedAt.map(ts) ?? "未知时间"
                    m.append("- \(ts(error.at)) · \(error.title)（\(error.sectionID)）· 原因=\(error.message) · 已恢复=\(resolvedText)")
                }
            }
        }

        m.append("---------------- 历史轮次摘要 ----------------")
        if input.archivedRounds.isEmpty {
            m.append("无归档轮次")
        } else {
            for archived in input.archivedRounds {
                let endText = archived.endedAt.map(ts) ?? "进行中"
                m.append("- \(archived.id) · 开始 \(ts(archived.startedAt)) · 结束 \(endText) · 数据段 \(archived.sections.count) · 车辆 \(archived.vehicleLabel)")
            }
        }

        m.append("---------------- 手动标记 ----------------")
        if round.markers.isEmpty {
            m.append("无手动标记")
        } else {
            for marker in round.markers.sorted(by: { $0.at < $1.at }) {
                let noteText: String
                if let note = marker.note, !note.isEmpty {
                    noteText = " · \(note)"
                } else {
                    noteText = ""
                }
                m.append("- \(formatOffset(marker.offsetSeconds))（\(ts(marker.at))）· \(marker.kind.label)\(noteText)")
            }
        }

        if let warning = input.storageWarning, !warning.isEmpty {
            m.append("---------------- 存储告警 ----------------")
            m.append("存储告警：\(warning)")
        }

        m.append("---------------- 文件保存 ----------------")
        if input.fileSaved {
            m.append("已另存不可变文件：\(input.fileURL?.path ?? "（路径未记录）")")
        } else {
            m.append("未写入本地文件：\(input.fileError ?? "未保存")（仍可复制/分享当前内容）")
        }

        let manifest = m.joined(separator: "\n")

        // 4) 不可变全文
        var t: [String] = [manifest, ""]
        t.append("==================== 采集向导记录 ====================")
        if round.steps.isEmpty {
            t.append("无步骤记录")
            t.append("")
        } else {
            for (index, step) in round.steps.enumerated() {
                t.append("[\(index + 1)] \(step.title) · 状态=\(step.status.label)")
                t.append("说明：\(step.purpose)")
                let resultSummary: String
                if step.id == DebugStepID.probe {
                    resultSummary = input.probeCount > 0 ? step.summary : "暂无探测记录（状态=\(step.status.label)）"
                } else {
                    resultSummary = step.summary
                }
                t.append("结果：\(resultSummary)")
                if let guidance = step.guidance, !guidance.isEmpty {
                    t.append("怎么办：\(guidance)")
                }
                if let updatedAt = step.updatedAt {
                    t.append("更新时间：\(ts(updatedAt))")
                }
                if step.attempts.isEmpty {
                    t.append("尝试记录：无")
                } else {
                    t.append("尝试记录：")
                    for attempt in step.attempts {
                        let guidanceText = attempt.guidance?.isEmpty == false ? "；怎么办：\(attempt.guidance ?? "")" : ""
                        t.append("- \(ts(attempt.at)) [\(attempt.status.label)] \(attempt.summary)\(guidanceText)")
                    }
                }
                t.append("")
            }
        }

        t.append("==================== 当前数据段 ====================")
        if round.sections.isEmpty {
            t.append("尚未采集到数据段。")
            t.append("")
        } else {
            for section in round.sections {
                let isPlaceholderSection = placeholder(section)
                let latest = DebugHistoryPolicy.latestSnapshot(for: section.id, in: round.snapshots, includePlaceholder: true)?.collectedAt
                let timeText = latest.map(ts) ?? "未记录"
                let stateText = isPlaceholderSection ? "仅占位（未采集）" : "正常"
                t.append("==================== \(section.title) [\(section.id)] · 采集时间=\(timeText) · \(stateText) ====================")
                t.append(section.text)
                t.append("")
            }
        }

        t.append("==================== 历史成功快照全文 ====================")
        if round.snapshots.isEmpty {
            t.append("无历史成功快照")
            t.append("")
        } else {
            for sectionID in snapshotSectionIDs {
                for snapshot in DebugHistoryPolicy.snapshots(for: sectionID, in: round.snapshots) {
                    let placeholderText = snapshot.isPlaceholder ? " · 仅占位" : ""
                    t.append("==================== 历史快照 · \(snapshot.title) [\(snapshot.sectionID)] · \(ts(snapshot.collectedAt)) · roundID=\(snapshot.roundID)\(placeholderText) ====================")
                    t.append(snapshot.text)
                    t.append("")
                }
            }
        }

        t.append("==================== 最近采集错误 ====================")
        if round.errors.isEmpty {
            t.append("无采集错误")
            t.append("")
        } else {
            for error in round.errors.sorted(by: { $0.at < $1.at }) {
                t.append("[\(ts(error.at))] \(error.title) [\(error.sectionID)] · roundID=\(error.roundID)")
                t.append(error.message)
                if let resolvedAt = errorResolution(for: error, in: round) {
                    t.append("状态：已恢复（后续成功快照 \(ts(resolvedAt))）")
                } else {
                    t.append("状态：未解决")
                }
                t.append("")
            }
        }

        t.append("==================== 手动标记 ====================")
        if round.markers.isEmpty {
            t.append("无手动标记")
            t.append("")
        } else {
            for marker in round.markers.sorted(by: { $0.at < $1.at }) {
                let noteText: String
                if let note = marker.note, !note.isEmpty {
                    noteText = " · \(note)"
                } else {
                    noteText = ""
                }
                t.append("- \(formatOffset(marker.offsetSeconds))（\(ts(marker.at))）· \(marker.kind.label)\(noteText)")
            }
            t.append("")
        }

        if let live = input.liveProbeSection {
            t.append("==================== \(live.title) [\(live.id)]（实时） ====================")
            t.append(live.text)
            t.append("")
        }

        let text = t.joined(separator: "\n")

        // 5) 结果分类
        let items = resultItems(
            round: round,
            runningStepID: input.runningStepID,
            hasUsableSceneList: input.hasUsableSceneList,
            localRawStatus: input.localRawStatus,
            probeCount: input.probeCount,
            localEvidence: input.localEvidence,
            markers: round.markers
        )

        return DebugPreparedExport(
            id: UUID(),
            roundID: round.id,
            preparedAt: input.preparedAt,
            endedAt: input.endedAt,
            revision: input.revision,
            manifest: manifest,
            text: text,
            fileURL: input.fileURL,
            fileSaved: input.fileSaved,
            fileError: input.fileError,
            complete: complete,
            missingNotes: notes,
            resultItems: items,
            localFingerprint: input.localFingerprint
        )
    }
}

// MARK: - 充电状态摘要（调试采集附加段，纯逻辑）

enum DebugChargeSummary {
    /// 当前轮次充电数据段文案：有充电字段时返回摘要；缺失时返回明确占位（不覆盖历史快照）。
    static func sectionText(fromEntireCarInfo data: CarJSON, snapshot: CarSnapshot) -> String {
        let text = text(fromEntireCarInfo: data, snapshot: snapshot)
        if text.isEmpty {
            return "本次整车响应未包含充电相关字段（历史快照保留）"
        }
        return text
    }

    static func text(fromEntireCarInfo data: CarJSON, snapshot: CarSnapshot) -> String {
        let root = data.objectValue ?? [:]
        let hv = ci(root, "hvBattery")?.objectValue ?? [:]
        let imcu = ci(root, "imcuCharge")?.objectValue ?? [:]
        let bmsChrgCtrl = ci(root, "bmsChrgCtrl")?.objectValue
        let bmsDsChrgCtrl = ci(root, "bmsDsChrgCtrl")?.objectValue
        let door = ci(root, "door")?.objectValue ?? [:]
        let period = ci(root, "period")?.objectValue ?? [:]

        let hasChargingRelated = !hv.isEmpty || !imcu.isEmpty || bmsChrgCtrl != nil || bmsDsChrgCtrl != nil
            || periodHasAnyChargingKey(period)
        guard hasChargingRelated else { return "" }

        var lines: [String] = []

        let statusCode = ci(hv, "bmsChargeStatus")?.intValue
        let statusLabel = chargeStatusLabel(code: statusCode)
        if let statusCode {
            lines.append("充电状态：\(statusCode) \(statusLabel)")
        } else {
            lines.append("充电状态：未知")
        }

        lines.append("充电中：\(yesNoUnknown(isCharging(code: statusCode)))")
        lines.append("放电中：\(yesNoUnknown(isDischarging(code: statusCode)))")

        lines.append("当前电量：\(percentText(snapshot.battery?.soc))")
        if let limit = snapshot.battery?.chargeLimitPct, limit.isFinite {
            lines.append("充电上限：\(formatNumber(limit))%")
        } else {
            lines.append("充电上限：未知")
        }
        lines.append("续航：\(kmText(snapshot.battery?.rangeKm))")
        lines.append("电池健康：\(percentText(snapshot.battery?.sohPct))")

        if let remain = snapshot.battery?.remainMin, remain > 0 {
            lines.append("充电剩余时间：\(remain) 分钟")
        } else {
            lines.append("充电剩余时间：未知")
        }

        lines.append("充电口盖：\(chargeCapText(ci(door, "chargeCapOpenStatus")?.intValue))")

        if let stopReason = ci(hv, "bmsChrgSpRsn")?.intValue {
            lines.append("充电停止原因码：\(stopReason)")
        }
        if let dschrgStop = ci(bmsDsChrgCtrl ?? [:], "bmsDsChrgSpRsn")?.intValue {
            lines.append("放电停止原因码：\(dschrgStop)")
        }

        if let v12 = number(ci(period, "battVoltage")) {
            lines.append("12V 电压：\(formatNumber(v12)) V")
        } else {
            lines.append("12V 电压：未知")
        }

        let packVol = number(ci(period, "bmsPackVol"))
        let packCrnt = number(ci(period, "bmsPackCrnt"))
        let packSoc = number(ci(period, "bmsPackSocDsp")) ?? number(ci(period, "bmsPackSoc")) ?? number(ci(period, "battSoc"))
        lines.append("电池包电压：\(packVol.map { "\(formatNumber($0)) V" } ?? "未知")")
        lines.append("电池包电流：\(packCrnt.map { "\(formatNumber($0)) A" } ?? "未知")")
        lines.append("电池包 SOC：\(packSoc.map { "\(formatNumber($0))%" } ?? "未知")")

        if let rawSnippet = rawSnippetJSON(root: root, hv: hv, imcu: imcu, bmsChrgCtrl: bmsChrgCtrl, bmsDsChrgCtrl: bmsDsChrgCtrl, door: door, period: period) {
            lines.append("")
            lines.append("充电相关原始字段（不含 PII）：")
            lines.append(rawSnippet)
        }

        return lines.joined(separator: "\n")
    }

    private static let periodChargingKeys: [String] = [
        "battSoc", "bmsPackSocDsp", "bmsPackSoc", "bmsPackSoh",
        "bmsPackVol", "bmsPackCrnt", "battVoltage",
        "chargingRemainTime", "chrgngSpdngTime",
        "imcuChrgngEstdElecRng", "imcuDschrgngEstdElecRng", "imcuVehElecRng",
        "eventTime"
    ]

    private static func periodHasAnyChargingKey(_ period: [String: CarJSON]) -> Bool {
        guard !period.isEmpty else { return false }
        for key in periodChargingKeys where ci(period, key) != nil {
            return true
        }
        return false
    }

    private static func rawSnippetJSON(
        root: [String: CarJSON],
        hv: [String: CarJSON],
        imcu: [String: CarJSON],
        bmsChrgCtrl: [String: CarJSON]?,
        bmsDsChrgCtrl: [String: CarJSON]?,
        door: [String: CarJSON],
        period: [String: CarJSON]
    ) -> String? {
        var out: [String: Any] = [:]
        if !hv.isEmpty, let obj = jsonObject(ci(root, "hvBattery")) { out["HVBattery"] = obj }
        if !imcu.isEmpty, let obj = jsonObject(ci(root, "imcuCharge")) { out["IMCUCharge"] = obj }
        if let bmsChrgCtrl, !bmsChrgCtrl.isEmpty, let obj = jsonObject(ci(root, "bmsChrgCtrl")) { out["BMSChrgCtrl"] = obj }
        if let bmsDsChrgCtrl, !bmsDsChrgCtrl.isEmpty, let obj = jsonObject(ci(root, "bmsDsChrgCtrl")) { out["BMSDsChrgCtrl"] = obj }
        if !door.isEmpty, let obj = jsonObject(ci(root, "door")) { out["Door"] = obj }

        if !period.isEmpty {
            var picked: [String: Any] = [:]
            for key in periodChargingKeys {
                if let value = ci(period, key), let any = jsonAny(value) {
                    picked[canonicalPeriodKey(key, in: period)] = any
                }
            }
            if !picked.isEmpty { out["Period"] = picked }
        }

        guard !out.isEmpty else { return nil }
        guard JSONSerialization.isValidJSONObject(out),
              let data = try? JSONSerialization.data(withJSONObject: out, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }

    private static func canonicalPeriodKey(_ needle: String, in period: [String: CarJSON]) -> String {
        let lower = needle.lowercased()
        for key in period.keys where key.lowercased() == lower {
            return key
        }
        return needle
    }

    private static func ci(_ dict: [String: CarJSON], _ key: String) -> CarJSON? {
        if let value = dict[key] { return value }
        let lower = key.lowercased()
        for (k, v) in dict where k.lowercased() == lower {
            return v
        }
        return nil
    }

    private static func number(_ value: CarJSON?) -> Double? {
        value?.doubleValue
    }

    private static func chargeStatusLabel(code: Int64?) -> String {
        guard let code else { return "未知" }
        switch Int(code) {
        case 0: return "未插枪"
        case 1: return "慢充中"
        case 2: return "充电完成"
        case 3: return "电池均衡"
        case 4: return "充电异常"
        case 5: return "连接中"
        case 6: return "充放电枪异常"
        case 7: return "已连接未充电"
        case 8: return "充电中止"
        case 9: return "充电已预约"
        case 10: return "快充中"
        case 11: return "放电枪已连接"
        case 12: return "混合充电中"
        case 13: return "放电中"
        case 14: return "放电中止"
        case 15: return "放电结束"
        default: return "未知"
        }
    }

    private static func isCharging(code: Int64?) -> Bool? {
        guard let code else { return nil }
        return [1, 10, 12].contains(Int(code))
    }

    private static func isDischarging(code: Int64?) -> Bool? {
        guard let code else { return nil }
        return Int(code) == 13
    }

    private static func yesNoUnknown(_ value: Bool?) -> String {
        guard let value else { return "未知" }
        return value ? "是" : "否"
    }

    private static func chargeCapText(_ value: Int64?) -> String {
        guard let value else { return "未知" }
        switch Int(value) {
        case 1: return "打开"
        case 0: return "关闭"
        default: return "未知(\(value))"
        }
    }

    private static func percentText(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "未知" }
        return "\(formatNumber(value))%"
    }

    private static func kmText(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "未知" }
        return "\(formatNumber(value)) km"
    }

    private static func formatNumber(_ value: Double) -> String {
        if value.rounded() == value {
            return String(format: "%.0f", value)
        }
        let raw = String(format: "%.2f", value)
        var trimmed = raw
        while trimmed.contains(".") && trimmed.hasSuffix("0") {
            trimmed.removeLast()
        }
        if trimmed.hasSuffix(".") { trimmed.removeLast() }
        return trimmed
    }

    private static func jsonAny(_ value: CarJSON) -> Any? {
        switch value {
        case .string(let v): return v
        case .int(let v): return v
        case .double(let v): return v
        case .bool(let v): return v
        case .null: return NSNull()
        case .array(let arr): return arr.compactMap { jsonAny($0) }
        case .object(let obj):
            var out: [String: Any] = [:]
            for (k, v) in obj {
                if let any = jsonAny(v) { out[k] = any }
            }
            return out
        }
    }

    private static func jsonObject(_ value: CarJSON?) -> Any? {
        guard let value else { return nil }
        return jsonAny(value)
    }
}
