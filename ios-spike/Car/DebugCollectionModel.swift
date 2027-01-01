import Foundation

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
            return trimmed == "暂无停车周期记录"
        case "background":
            return trimmed.contains("暂无后台事件")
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
    /// 返回最大且不晚于 reference+86400 的 Date；解析不到返回 nil。
    static func latestEventDate(in texts: [String], reference: Date, calendar: Calendar = .current) -> Date? {
        let joined = texts.filter { !$0.isEmpty }.joined(separator: "\n")
        guard !joined.isEmpty else { return nil }
        let pattern = "(?<!\\d)(\\d{4})-(\\d{2})-(\\d{2}) (\\d{2}):(\\d{2}):(\\d{2})|(?<![\\d-])(\\d{2})-(\\d{2}) (\\d{2}):(\\d{2}):(\\d{2})"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = joined as NSString
        let cutoff = reference.addingTimeInterval(86400)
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
    static func resultItems(round: DebugRound, runningStepID: String?, hasUsableSceneList: Bool, localRawStatus: DebugLocalRawStatus, probeCount: Int) -> [DebugResultItem] {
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
            let failureText = summary.isEmpty ? (latestError?.message ?? "无错误详情") : summary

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
        let validSections = round.sections.filter { !DebugSectionQuality.isPlaceholder(sectionID: $0.id, text: $0.text) }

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
        for section in round.sections where DebugSectionQuality.isPlaceholder(sectionID: section.id, text: section.text) {
            rawNotes.append("数据段「\(section.title)」仅占位/未采集")
        }
        if validSections.isEmpty {
            rawNotes.append("本轮尚未采集任何有效数据段（仅向导记录）")
        }
        if !round.errors.isEmpty {
            rawNotes.append("存在 \(round.errors.count) 条采集错误（见最近采集错误）")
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
                let placeholder = DebugSectionQuality.isPlaceholder(sectionID: section.id, text: section.text)
                let latest = DebugHistoryPolicy.latestSnapshot(for: section.id, in: round.snapshots, includePlaceholder: true)?.collectedAt
                let timeText = latest.map(ts) ?? "未记录"
                m.append("- \(section.title) [\(section.id)] · 采集时间=\(timeText) · 状态=\(placeholder ? "仅占位（未采集）" : "正常") · 字数=\(section.charCount)")
            }
        }

        if let eventAt = input.latestEventAt {
            let relation = input.preparedAt >= eventAt ? "晚于" : "早于"
            let gap = Int(abs(input.preparedAt.timeIntervalSince(eventAt)))
            m.append("最新事件时间（本机日志文本推断）：\(ts(eventAt))；准备时间\(relation)该事件（相差 \(gap) 秒）")
        } else {
            m.append("最新事件时间：无法确认（本机日志文本未解析到事件时间，无法确认是否覆盖最新后台事件）")
        }
        m.append("本机原始日志状态：\(input.localRawStatus.label)")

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
            for error in round.errors.sorted(by: { $0.at < $1.at }) {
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
                let placeholder = DebugSectionQuality.isPlaceholder(sectionID: section.id, text: section.text)
                let latest = DebugHistoryPolicy.latestSnapshot(for: section.id, in: round.snapshots, includePlaceholder: true)?.collectedAt
                let timeText = latest.map(ts) ?? "未记录"
                let stateText = placeholder ? "仅占位（未采集）" : "正常"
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
            probeCount: input.probeCount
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
            resultItems: items
        )
    }
}
