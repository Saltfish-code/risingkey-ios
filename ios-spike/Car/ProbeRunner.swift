import Foundation
import Combine

/// 真机字段探测的执行器：单条提交、轮询回执、记录结果、保存「确认档位」。
/// 只在用户明确操作时发送；不自动重试，不保存 clientId / eventId / 原始响应。
@MainActor
final class ProbeRunner: ObservableObject {
    @Published private(set) var records: [ProbeRecord] = []
    @Published private(set) var running = false
    @Published var lastMessage: String?

    private var client: CarCloudClient?
    private(set) var vin = ""
    private(set) var clientId = "risingkey-ios"
    private var gate = ProbeSafetyGate()
    private let logStore: ProbeLogStoring
    private let profileStore: CommandProfileStoring

    init(logStore: ProbeLogStoring = UserDefaultsProbeLogStore(),
         profileStore: CommandProfileStoring = UserDefaultsCommandProfileStore()) {
        self.logStore = logStore
        self.profileStore = profileStore
        self.records = logStore.load()
    }

    var isConfigured: Bool {
        client != nil && !vin.isEmpty
    }

    func configure(client: CarCloudClient?, vin: String, clientId: String) {
        self.client = client
        self.vin = vin
        self.clientId = clientId.isEmpty ? "risingkey-ios" : clientId
    }

    /// 发送一条探测。返回记录；未发送时返回 nil 并设置 `lastMessage`。
    func send(plan: ProbePlan, candidateIndex: Int, safetyConfirmed: Bool, snapshotBefore: String) async -> ProbeRecord? {
        guard let client, isConfigured else {
            lastMessage = "未接入云端会话，无法发送探测"
            return nil
        }
        guard let probe = CloudCommandResolver.probe(plan.command, candidateIndex: candidateIndex) else {
            lastMessage = "该动作没有可用的云端候选字段"
            return nil
        }
        let decision = gate.check(now: ProcessInfo.processInfo.systemUptime,
                                  safetyConfirmed: safetyConfirmed, inFlight: running)
        switch decision {
        case .allow:
            break
        case .needsConfirmation:
            lastMessage = "请先勾选安全确认"
            return nil
        case .busy:
            return nil
        case .cooldown(let retryAfter):
            lastMessage = String(format: "请等待 %.0f 秒再发送", retryAfter)
            return nil
        case .limitReached:
            lastMessage = "本次已达探测上限，请重启应用后再试"
            return nil
        }
        running = true
        defer { running = false }
        gate.recordSend(now: ProcessInfo.processInfo.systemUptime)
        lastMessage = nil

        var record = ProbeRecord(id: UUID(), at: Date(), title: plan.title,
                                 contractType: plan.command.contractType, commandType: probe.type,
                                 candidateIndex: candidateIndex, application: .object(probe.candidate.application),
                                 httpStatus: nil, businessCode: nil, businessMessage: nil,
                                 resultSummary: nil, stateBefore: snapshotBefore, stateAfter: nil,
                                 verdict: .pending, note: probe.candidate.note)
        let request = CloudCommandRequest(commandType: probe.type,
                                          application: probe.candidate.application,
                                          clientId: clientId, needSendMsg: 0,
                                          timestampMs: Int64(Date().timeIntervalSince1970 * 1000))
        guard let body = request.body() else {
            record.verdict = .failed
            record.note = "请求体构造失败"
            return append(record)
        }
        do {
            let data = try await client.submitVehicleCommand(body, commandType: probe.type)
            record.httpStatus = 200
            record.submitResponse = Self.prettyJSON(data)
            let object = data.objectValue
            record.businessCode = object?["code"]?.intValue.map { Int($0) }
            record.businessMessage = object?["message"]?.stringValue ?? object?["msg"]?.stringValue
            let eventId = object?["eventId"]?.receiptEventIdText ?? ""
            if eventId.isEmpty {
                record.verdict = .unknown
                record.note = "受理响应缺少 eventId"
                return append(record)
            }
            // 轮询回执最多 10 次，每次间隔 1 秒；只记录脱敏摘要。
            // state=-1 准备执行 / state=1 执行中属于处理中，要继续轮询到终态。
            var lastSummary: CommandResultSummary?
            for _ in 0..<10 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                do {
                    let resultData = try await client.vehicleCommandResult(clientId: clientId, eventId: eventId)
                    var snapshots = record.pollSnapshots ?? []
                    snapshots.append(Self.prettyJSON(resultData))
                    record.pollSnapshots = snapshots
                    if let summary = CommandResultParser.summarize(data: resultData, clientId: clientId, eventId: eventId) {
                        record.resultSummary = summary.displaySummary
                        lastSummary = summary
                        if summary.hasControlResult && !summary.isPendingControlResult { break }
                    }
                } catch {
                    record.note = "回执查询失败，结果未知"
                    break
                }
            }
            if let summary = lastSummary {
                if summary.hasControlResult && !summary.isPendingControlResult {
                    if summary.controlState != 0 {
                        record.verdict = .failed
                        let failureNote = summary.failureMessage.map { "车辆未执行：\($0)" } ?? "车辆未执行该指令"
                        record.note = record.note.isEmpty ? failureNote : "\(record.note)；\(failureNote)"
                    }
                } else if summary.isPendingControlResult {
                    let pendingNote = "仍在执行中"
                    if record.note.isEmpty {
                        record.note = pendingNote
                    } else if !record.note.contains(pendingNote) {
                        record.note = "\(record.note)；\(pendingNote)"
                    }
                }
            }
            if record.resultSummary == nil { record.note = "未取得 controlResult 回执" }
        } catch let error as CarCloudError {
            switch error {
            case .business(let code, let message):
                record.businessCode = code
                record.businessMessage = message
            case .http(let code):
                record.httpStatus = code
            case .transport:
                record.note = "网络异常，结果未知"
            default:
                record.businessMessage = error.userMessage
            }
        } catch {
            record.note = "发送失败，结果未知"
        }
        return append(record)
    }

    private func append(_ record: ProbeRecord) -> ProbeRecord {
        records.insert(record, at: 0)
        logStore.save(records)
        return record
    }

    /// 用户现场核实后给记录定论；只有「已确认有效」会写入已确认档位。
    func setVerdict(_ verdict: ProbeVerdict, for recordID: UUID, stateAfter: String? = nil) {
        guard let index = records.firstIndex(where: { $0.id == recordID }) else { return }
        records[index].verdict = verdict
        if let stateAfter { records[index].stateAfter = stateAfter }
        if verdict == .confirmed {
            _ = ProbeEvaluation.confirm(record: records[index], store: profileStore)
        }
        logStore.save(records)
    }

    func updateNote(_ note: String, for recordID: UUID) {
        guard let index = records.firstIndex(where: { $0.id == recordID }) else { return }
        records[index].note = String(note.prefix(120))
        logStore.save(records)
    }

    func setStateAfter(_ text: String, for recordID: UUID) {
        guard let index = records.firstIndex(where: { $0.id == recordID }) else { return }
        records[index].stateAfter = text
        logStore.save(records)
    }

    func clearRecords() {
        records = []
        logStore.save(records)
    }

    func confirmedProfile(for contractType: String) -> ConfirmedCommandProfile? {
        profileStore.profile(forContractType: contractType)
    }

    static func prettyJSON(_ value: CarJSON) -> String {
        guard let compact = value.encodedString(), let data = compact.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: pretty, encoding: .utf8) else {
            return value.encodedString() ?? "null"
        }
        return text
    }
}
