import Foundation

enum FakeSceneCloseEffect {
    case stop
    case keepRunning
    case clearStatus
    case setStatus(Int)
    case removeScene
}

@MainActor
final class FakeCarService: CarServicing {
    var isMock: Bool = true
    var snapshot: CarSnapshot = CarSnapshot()
    var scenes: [TravelScene] = []
    var trips: TripsPayload = .empty

    var submitCount = 0
    var submittedCommands: [CarCommand] = []
    var submittedContractTypes: [String] = []
    var submitResults: [CloudSubmitResult] = []
    var pollOutcomes: [String: [CommandRunPolicy.Outcome]] = [:]
    var pollDelayNanoseconds: UInt64 = 0
    var submitDelayNanoseconds: UInt64 = 0

    var chargeSubmitCount = 0
    var chargeSubmittedContractTypes: [String] = []
    var chargePollOutcomes: [String: [CommandRunPolicy.Outcome]] = [:]

    var fetchSnapshotPlan: [(delayNanoseconds: UInt64, result: Result<CarSnapshot, Error>)] = []
    var fetchSnapshotCount = 0

    var sceneExecuteDelayNanoseconds: UInt64 = 0
    var sceneCloseDelayNanoseconds: UInt64 = 0
    var sceneUpdateDelayNanoseconds: UInt64 = 0
    /// 默认关闭接口成功即把对应场景状态改为已停止；其它取值模拟关闭后仍在运行、缺状态码、未知码或场景缺失。
    var closeEffect: FakeSceneCloseEffect = .stop
    var executeSceneCount = 0
    var closeSceneCount = 0
    var updateSceneCount = 0
    var updateSceneResult: [TravelScene]?
    var updateShouldFail = false
    var updateDetails: [CarJSON] = []
    var fetchScenesCount = 0
    var fetchScenesShouldFail = false
    var fetchSceneDetailShouldFail = false
    var updateRefreshFailureMessage: String?
    var updateSceneOutcomeQueue: [Result<SceneUpdateOutcome, CarCloudError>] = []
    var executedSceneIds: [Int64] = []
    var closedSceneIds: [Int64] = []

    func fetchSnapshot() async throws -> CarSnapshot {
        fetchSnapshotCount += 1
        if !fetchSnapshotPlan.isEmpty {
            let plan = fetchSnapshotPlan.removeFirst()
            if plan.delayNanoseconds > 0 {
                try await Task.sleep(nanoseconds: plan.delayNanoseconds)
            }
            return try plan.result.get()
        }
        return snapshot
    }
    func wakeUp() async throws { }
    func fetchTrips(period: TripPeriod) async throws -> TripsPayload { trips }
    func fetchScenes() async throws -> [TravelScene] {
        fetchScenesCount += 1
        if fetchScenesShouldFail { throw CarCloudError.transport("x") }
        return scenes
    }
    func fetchSceneDetail(_ scene: TravelScene) async throws -> TravelScene {
        if fetchSceneDetailShouldFail { throw CarCloudError.business(code: 1, message: "详情失败") }
        return scenes.first { $0.sceneId == scene.sceneId } ?? scene
    }
    func executeScene(_ scene: TravelScene) async throws {
        executeSceneCount += 1
        executedSceneIds.append(scene.sceneId)
        if sceneExecuteDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: sceneExecuteDelayNanoseconds)
        }
        if let index = scenes.firstIndex(where: { $0.sceneId == scene.sceneId }) {
            scenes[index].statusCode = 1
        }
    }
    func closeScene(_ scene: TravelScene) async throws {
        closeSceneCount += 1
        closedSceneIds.append(scene.sceneId)
        if sceneCloseDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: sceneCloseDelayNanoseconds)
        }
        if let index = scenes.firstIndex(where: { $0.sceneId == scene.sceneId }) {
            switch closeEffect {
            case .stop:
                scenes[index].statusCode = 0
            case .keepRunning:
                break
            case .clearStatus:
                scenes[index].statusCode = nil
            case .setStatus(let code):
                scenes[index].statusCode = code
            case .removeScene:
                scenes.remove(at: index)
            }
        }
    }
    func updateScene(_ detail: CarJSON) async throws -> SceneUpdateOutcome {
        updateSceneCount += 1
        updateDetails.append(detail)
        if sceneUpdateDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: sceneUpdateDelayNanoseconds)
        }
        if !updateSceneOutcomeQueue.isEmpty {
            return try updateSceneOutcomeQueue.removeFirst().get()
        }
        if updateShouldFail {
            throw CarCloudError.business(code: 1, message: "保存失败")
        }
        if let message = updateRefreshFailureMessage {
            return .savedNeedsReload(message)
        }
        return .saved(updateSceneResult ?? scenes)
    }

    func submitCloudCommand(_ resolved: ResolvedCloudCommand, clientId: String) async throws -> CloudSubmitResult {
        if submitDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: submitDelayNanoseconds)
        }
        submitCount += 1
        submittedContractTypes.append(resolved.contractType)
        if !submitResults.isEmpty {
            return submitResults.removeFirst()
        }
        let id = "cmd-\(submitCount)"
        return CloudSubmitResult(commandId: id, eventId: "evt-\(submitCount)", channel: .cloud)
    }

    func pollCloudCommand(commandId: String, eventId: String, clientId: String) async throws -> CommandRunPolicy.Outcome {
        if pollDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: pollDelayNanoseconds)
        }
        guard var queue = pollOutcomes[commandId], !queue.isEmpty else {
            return .pending
        }
        let outcome = queue.removeFirst()
        pollOutcomes[commandId] = queue
        return outcome
    }

    func submitChargeCommand(_ command: CarChargeCommand) async throws -> CloudSubmitResult {
        chargeSubmitCount += 1
        chargeSubmittedContractTypes.append(command.contractType)
        let id = "chg-\(chargeSubmitCount)"
        return CloudSubmitResult(commandId: id, eventId: "evt-\(chargeSubmitCount)", channel: .cloud)
    }

    func pollChargeCommand(commandId: String, eventId: String) async throws -> CommandRunPolicy.Outcome {
        guard var queue = chargePollOutcomes[commandId], !queue.isEmpty else {
            return .pending
        }
        let outcome = queue.removeFirst()
        chargePollOutcomes[commandId] = queue
        return outcome
    }
}

@MainActor
final class FakeKeyBridge: VehicleKeyBridge {
    var state: VehicleKeyState = VehicleKeyState()
    var onStateChange: (@MainActor (VehicleKeyState) -> Void)?

    func setPassiveArmed(_ enabled: Bool) async throws { state.passiveArmed = enabled }
    func setSensitivity(_ level: KeySensitivity) async throws { state.sensitivity = level }
    func rkeLock() async -> CarCommandReceipt { makeReceipt("lock") }
    func rkeUnlock() async -> CarCommandReceipt { makeReceipt("unlock") }
    func rkeOpenTrunk() async -> CarCommandReceipt { makeReceipt("trunk") }
    func rkeSeek(durationSec: Int) async -> CarCommandReceipt { makeReceipt("seek") }
    func rkeStopSeek() async -> CarCommandReceipt { makeReceipt("stopSeek") }

    private func makeReceipt(_ label: String) -> CarCommandReceipt {
        CarCommandReceipt(id: "ble-\(label)", commandType: label, label: label, channel: .ble,
                          status: .failed, acceptedAt: Date(), completedAt: Date(), error: .bleUnavailable, detail: nil)
    }
}

@main
struct CarStoreChecks {
    static func main() async {
        await run()
    }

    @MainActor
    static func run() async {
        var count = 0
        func check(_ condition: Bool, _ message: String = "", line: UInt = #line) {
            precondition(condition, "CarStore 检查失败: \(message)", line: line)
            count += 1
        }

        func waitUntil(_ timeout: Double = 2.0, _ condition: @escaping @MainActor () -> Bool) async -> Bool {
            let deadline = Date().timeIntervalSince1970 + timeout
            while Date().timeIntervalSince1970 < deadline {
                if condition() { return true }
                try? await Task.sleep(nanoseconds: 10_000_000)
            }
            return condition()
        }

        // MARK: M02 timeout -> review retained, dismiss keeps block, reopen, acknowledge clears
        do {
            let fake = FakeCarService()
            fake.isMock = true
            fake.pollOutcomes["cmd-1"] = [.pending, .pending, .pending, .pending]
            fake.pollOutcomes["cmd-2"] = [.confirmed(detail: "ok")]
            let limits = CommandRunPolicy.Limits(pollInterval: 0.02, pollTimeout: 0.12, cooldown: 0.05, highRiskCooldown: 0.05)
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", policy: CommandRunPolicy(limits: limits))

            let admission = store.send(.climatePower(on: true))
            check(admission.isAccepted, "timeout case accepted")

            let timeoutSeen = await waitUntil {
                store.activeReceipt?.status == .timeout && store.needsReview
            }
            check(timeoutSeen, "timeout observed")
            check(store.needsReview == true, "needsReview after timeout")
            check(store.reviewReceipt?.status == .timeout, "reviewReceipt timeout")
            check(store.reviewReceipt?.error == .commandTimeout, "timeout error kept")
            check(store.reviewReceipt?.commandType == "acSwitch" || store.reviewReceipt?.label == "空调开启", "timeout receipt identity")
            check(store.blockedLabel == "空调开启", "blocked label kept")

            store.dismissReceipt()
            check(store.activeReceipt == nil, "dismiss clears activeReceipt")
            check(store.needsReview == true, "dismiss keeps needsReview")
            check(store.reviewReceipt != nil, "dismiss keeps reviewReceipt")

            store.reopenReview()
            check(store.activeReceipt?.status == .timeout, "reopen shows timeout receipt")
            check(store.activeReceipt?.error == .commandTimeout, "reopen keeps timeout error")

            let blocked = store.send(.climatePower(on: false))
            check(!blocked.isAccepted, "blocked while needsReview")
            check(blocked.rejectionReason?.contains("现场核实") == true, "blocked reason mentions review")
            check(fake.submitCount == 1, "no extra submit while blocked")

            store.acknowledgeReview()
            check(store.needsReview == false, "ack clears needsReview")
            check(store.reviewReceipt == nil, "ack clears reviewReceipt")
            check(store.activeReceipt == nil, "ack clears activeReceipt")
            check(store.blockedLabel == nil, "ack clears blockedLabel")

            let tooSoon = store.send(.climatePower(on: false))
            check(!tooSoon.isAccepted, "cooldown still applies after ack")
            check(tooSoon.rejectionReason?.contains("操作太频繁") == true, "cooldown reason")

            try? await Task.sleep(nanoseconds: 80_000_000)
            let afterCooldown = store.send(.climatePower(on: false))
            check(afterCooldown.isAccepted, "can send after cooldown")
            let secondSubmitted = await waitUntil { fake.submitCount >= 2 }
            check(secondSubmitted, "second submit happened")
            let secondDone = await waitUntil { store.lastOperation?.status == .confirmed && fake.submitCount >= 2 }
            check(secondDone, "second command confirmed")
        }

        // MARK: M04 sequence busy / dismiss does not break / cooldown blocks / cancel
        do {
            let fake = FakeCarService()
            fake.isMock = true
            // first command: pending then confirmed
            fake.pollOutcomes["cmd-1"] = [.pending, .pending, .confirmed(detail: "ok")]
            // second command: confirmed immediately
            fake.pollOutcomes["cmd-2"] = [.confirmed(detail: "ok")]
            let limits = CommandRunPolicy.Limits(pollInterval: 0.02, pollTimeout: 1.0, cooldown: 0.25, highRiskCooldown: 0.25)
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", policy: CommandRunPolicy(limits: limits))

            let adm = store.sendSequence([.climatePower(on: true), .climateTarget(celsius: 22)])
            check(adm.isAccepted, "sequence accepted")
            check(store.isCommandBusy == true, "busy after sequence start")

            let busyRejected = store.send(.climateTarget(celsius: 23))
            check(!busyRejected.isAccepted, "direct send rejected while busy")
            check(busyRejected.rejectionReason?.contains("还在执行") == true, "busy reason")

            let firstConfirmed = await waitUntil { store.lastOperation?.status == .confirmed && fake.submitCount == 1 }
            check(firstConfirmed, "first command confirmed")

            // cooldown window between steps: busy, cannot send
            let duringCooldown = store.send(.seatHeat(seat: .driver, level: 1))
            check(!duringCooldown.isAccepted, "send rejected during sequence cooldown")
            check(fake.submitCount == 1, "no extra submit during cooldown")

            // dismiss receipt should not break sequence continuation
            store.dismissReceipt()
            check(store.activeReceipt == nil, "receipt dismissed")

            let secondSubmitted = await waitUntil(2.0) { fake.submitCount == 2 }
            check(secondSubmitted, "second command submitted after cooldown despite dismiss")
            let finished = await waitUntil(2.0) { !store.isCommandBusy }
            check(finished, "sequence finished")
            check(store.lastOperation?.status == .confirmed, "last operation confirmed")
            check(fake.submittedContractTypes == ["climate.setPower", "climate.setTemperature"], "sequence order preserved")
        }

        // MARK: M04 cancel during cooldown allows immediate new send, old task does not clear new task
        do {
            let fake = FakeCarService()
            fake.isMock = true
            fake.pollOutcomes["cmd-1"] = [.confirmed(detail: "ok")]
            fake.pollOutcomes["cmd-2"] = [.confirmed(detail: "ok")]
            fake.pollOutcomes["cmd-3"] = [.confirmed(detail: "ok")]
            // cooldown 0.3s：序列会等 cooldown+0.15=0.45s；策略冷却 0.3s 后过期，但序列仍在等待。
            let limits = CommandRunPolicy.Limits(pollInterval: 0.02, pollTimeout: 1.0, cooldown: 0.3, highRiskCooldown: 0.3)
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", policy: CommandRunPolicy(limits: limits))

            let adm = store.sendSequence([.climatePower(on: true), .climateTarget(celsius: 22)])
            check(adm.isAccepted, "sequence accepted for cancel case")
            let firstDone = await waitUntil(1.0) { fake.submitCount == 1 && store.lastOperation?.status == .confirmed }
            check(firstDone, "first step done")

            // 等策略冷却过去，但序列仍在 cooldown+0.15 的等待窗口里。
            try? await Task.sleep(nanoseconds: 340_000_000)
            check(fake.submitCount == 1, "second step not submitted yet")

            store.cancelSequence()
            check(store.isCommandBusy == false, "cancel clears sequence busy during cooldown")

            let newAdm = store.send(.climatePower(on: false))
            check(newAdm.isAccepted, "new send accepted after cancel")
            let newDone = await waitUntil(1.0) { fake.submitCount == 2 && store.lastOperation?.status == .confirmed }
            check(newDone, "new command completed")

            // 等一段时间，确认旧序列不会补发第二步，也不会清掉新状态。
            try? await Task.sleep(nanoseconds: 300_000_000)
            check(fake.submitCount == 2, "old sequence did not submit second step")
            check(fake.submittedContractTypes == ["climate.setPower", "climate.setPower"], "cancelled sequence not resumed")
            check(store.isCommandBusy == false, "busy false after new command")
        }

        // MARK: M04 sequence stops on failure / no auto retry
        do {
            let fake = FakeCarService()
            fake.isMock = true
            fake.pollOutcomes["cmd-1"] = [.confirmed(detail: "ok")]
            fake.pollOutcomes["cmd-2"] = [.failed(.commandRejected)]
            let limits = CommandRunPolicy.Limits(pollInterval: 0.02, pollTimeout: 1.0, cooldown: 0.05, highRiskCooldown: 0.05)
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", policy: CommandRunPolicy(limits: limits))

            let adm = store.sendSequence([.climatePower(on: true), .climateTarget(celsius: 22)])
            check(adm.isAccepted, "sequence accepted for failure case")
            let done = await waitUntil(2.0) { fake.submitCount == 2 && !store.isCommandBusy }
            check(done, "sequence stopped after failure")
            check(store.lastOperation?.status == .failed, "failure recorded")
            check(store.needsReview == false, "no needsReview on certain failure")
            try? await Task.sleep(nanoseconds: 150_000_000)
            check(fake.submitCount == 2, "no auto retry")
        }

        func makeSnapshot(soc: Double) -> CarSnapshot {
            var s = CarSnapshot()
            s.battery = CarSnapshot.Battery(soc: soc, rangeKm: nil, charging: nil, chargeLimitPct: nil, remainMin: nil, sohPct: nil, chargeStatusCode: nil, chargePowerKw: nil)
            return s
        }

        // MARK: M05 refresh snapshot gate (stale success/failure/cancel discarded)
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let snap10 = makeSnapshot(soc: 10)
            let snap80 = makeSnapshot(soc: 80)
            fake.fetchSnapshotPlan = [
                (delayNanoseconds: 250_000_000, result: .success(snap10)),
                (delayNanoseconds: 20_000_000, result: .success(snap80))
            ]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", vehicleKey: "VIN-A")

            let a = Task { await store.refreshSnapshot(showSpinner: true) }
            try? await Task.sleep(nanoseconds: 30_000_000)
            let b = Task { await store.refreshSnapshot(showSpinner: true) }
            await b.value
            check(store.snapshot.battery?.soc == 80, "latest snapshot wins")
            check(store.lastError == nil, "latest success clears error")
            check(store.isLoadingSnapshot == false, "loading false after latest")
            await a.value
            check(store.snapshot.battery?.soc == 80, "stale success discarded")
            check(store.isLoadingSnapshot == false, "stale defer does not break loading")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let snap60 = makeSnapshot(soc: 60)
            fake.fetchSnapshotPlan = [
                (delayNanoseconds: 250_000_000, result: .failure(CarCloudError.transport("x"))),
                (delayNanoseconds: 20_000_000, result: .success(snap60))
            ]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", vehicleKey: "VIN-A")
            let a = Task { await store.refreshSnapshot(showSpinner: true) }
            try? await Task.sleep(nanoseconds: 30_000_000)
            let b = Task { await store.refreshSnapshot(showSpinner: true) }
            await b.value
            check(store.snapshot.battery?.soc == 60, "latest success after stale failure")
            check(store.lastError == nil, "stale failure not shown")
            check(store.isLoadingSnapshot == false, "loading false")
            await a.value
            check(store.snapshot.battery?.soc == 60, "stale failure did not overwrite")
            check(store.lastError == nil, "stale failure did not set error")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let snap70 = makeSnapshot(soc: 70)
            let snap99 = makeSnapshot(soc: 99)
            fake.fetchSnapshotPlan = [(delayNanoseconds: 0, result: .success(snap70))]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", vehicleKey: "VIN-A")
            await store.refreshSnapshot(showSpinner: false)
            check(store.snapshot.battery?.soc == 70, "seed snapshot")

            fake.fetchSnapshotPlan = [
                (delayNanoseconds: 250_000_000, result: .success(snap99)),
                (delayNanoseconds: 20_000_000, result: .failure(CarCloudError.transport("net")))
            ]
            let a = Task { await store.refreshSnapshot(showSpinner: true) }
            try? await Task.sleep(nanoseconds: 30_000_000)
            let b = Task { await store.refreshSnapshot(showSpinner: true) }
            await b.value
            check(store.lastError == "网络连接失败", "latest failure shown")
            check(store.snapshot.battery?.soc == 70, "failure keeps previous snapshot")
            check(store.isLoadingSnapshot == false, "loading false after latest failure")
            await a.value
            check(store.snapshot.battery?.soc == 70, "stale success discarded after failure")
            check(store.lastError == "网络连接失败", "stale success did not clear error")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let snap11 = makeSnapshot(soc: 11)
            let snap88 = makeSnapshot(soc: 88)
            fake.fetchSnapshotPlan = [
                (delayNanoseconds: 250_000_000, result: .success(snap11)),
                (delayNanoseconds: 20_000_000, result: .success(snap88))
            ]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", vehicleKey: "VIN-A")
            let a = Task { await store.refreshSnapshot(showSpinner: true) }
            try? await Task.sleep(nanoseconds: 30_000_000)
            a.cancel()
            let b = Task { await store.refreshSnapshot(showSpinner: true) }
            await b.value
            check(store.snapshot.battery?.soc == 88, "latest after cancel")
            check(store.lastError == nil, "no error after cancel+success")
            check(store.isLoadingSnapshot == false, "loading false after cancel")
            await a.value
            check(store.snapshot.battery?.soc == 88, "cancelled stale discarded")
            check(store.isLoadingSnapshot == false, "cancelled defer did not break loading")
        }

        // MARK: M07 scene action mutex / activeSceneJob closeable
        do {
            let fake = FakeCarService()
            fake.isMock = true
            fake.sceneExecuteDelayNanoseconds = 200_000_000
            let sceneA = TravelScene(sceneId: 1, name: "A", sceneCode: "summer", appointmentSwitch: nil, periodCount: nil, executeDuration: nil, startTime: nil, statusCode: nil, functions: [], periods: [], detailLoaded: false, rawDetail: nil)
            let sceneB = TravelScene(sceneId: 2, name: "B", sceneCode: "winter", appointmentSwitch: nil, periodCount: nil, executeDuration: nil, startTime: nil, statusCode: nil, functions: [], periods: [], detailLoaded: false, rawDetail: nil)
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")

            let first = Task { await store.executeScene(sceneA) }
            try? await Task.sleep(nanoseconds: 30_000_000)
            check(store.isSceneActionBusy == true, "scene busy while executing")
            check(store.sceneActionSceneId == sceneA.sceneId, "scene action owner is A")

            await store.executeScene(sceneB)
            check(fake.executeSceneCount == 1, "scene B rejected while A in flight")
            check(store.activeSceneJob == nil, "B did not create active job")

            await first.value
            check(fake.executeSceneCount == 1, "only A executed")
            check(store.activeSceneJob?.sceneId == sceneA.sceneId, "A became active job")
            check(store.isSceneActionBusy == false, "scene busy cleared")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let sceneA = TravelScene(sceneId: 1, name: "A", sceneCode: "summer", appointmentSwitch: nil, periodCount: nil, executeDuration: nil, startTime: nil, statusCode: nil, functions: [], periods: [], detailLoaded: false, rawDetail: nil)
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            await store.executeScene(sceneA)
            check(store.activeSceneJob?.sceneId == 1, "active scene set")

            await store.closeScene(sceneA)
            check(fake.closeSceneCount == 1, "close not blocked by activeSceneJob")
            check(store.activeSceneJob == nil, "active job cleared on close")
            check(store.isSceneActionBusy == false, "scene busy cleared after close")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            fake.sceneUpdateDelayNanoseconds = 150_000_000
            let raw1 = CarJSON.object(["sceneId": .int(1), "sceneName": .string("A")])
            let raw2 = CarJSON.object(["sceneId": .int(1), "sceneName": .string("B")])
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            fake.scenes = [TravelScene(sceneId: 1, name: "A", sceneCode: "summer", appointmentSwitch: nil, periodCount: nil, executeDuration: nil, startTime: nil, statusCode: nil, functions: [], periods: [], detailLoaded: false, rawDetail: nil)]
            fake.updateSceneResult = fake.scenes

            let u1 = Task { await store.updateScene(raw1) }
            try? await Task.sleep(nanoseconds: 30_000_000)
            check(store.isSceneActionBusy == true, "update busy")
            check(store.isSavingScene == true, "saving flag set")
            let ok2 = await store.updateScene(raw2)
            check(!ok2.isSaved, "second update rejected")
            check(fake.updateSceneCount == 1, "only first update submitted")
            let ok1 = await u1.value
            check(ok1.isSaved, "first update finished")
            check(store.isSceneActionBusy == false, "busy cleared after update")
            check(store.isSavingScene == false, "saving cleared")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            fake.updateShouldFail = true
            let sceneA = TravelScene(sceneId: 1, name: "A", sceneCode: "summer", appointmentSwitch: nil, periodCount: nil, executeDuration: nil, startTime: nil, statusCode: nil, functions: [], periods: [], detailLoaded: false, rawDetail: nil)
            fake.scenes = [sceneA]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            // seed scenes via refreshScenes
            await store.refreshScenes()
            let before = store.scenes
            let ok = await store.updateScene(.object(["sceneId": .int(1)]))
            check(ok.failureMessage == "保存失败", "failed update returns false")
            check(store.scenes == before, "failed update keeps old scenes")
            check(store.isSavingScene == false, "saving cleared after failure")
        }

        // MARK: M11 scene save vs refresh failure
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = TravelScene(sceneId: 101, name: "冬日出行", sceneCode: "winter", appointmentSwitch: true, periodCount: 1, executeDuration: nil, startTime: nil, statusCode: 0, functions: [], periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])], detailLoaded: true, rawDetail: .object(["sceneId": .int(101)]))
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            let before = store.scenes

            fake.updateRefreshFailureMessage = "场景列表读取失败"
            let out = await store.updateScene(.object(["sceneId": .int(101)]))
            check(out == .savedNeedsReload("场景列表读取失败"), "saved but refresh failed")
            check(out.isSaved, "isSaved true")
            check(store.sceneReloadNotice == "场景列表读取失败", "reload notice kept")
            check(fake.updateSceneCount == 1, "only one save")
            check(store.scenes == before, "old scenes kept")

            fake.updateRefreshFailureMessage = nil
            let newWinter = TravelScene(sceneId: 101, name: "冬日出行", sceneCode: "winter", appointmentSwitch: false, periodCount: 1, executeDuration: nil, startTime: nil, statusCode: 0, functions: [], periods: [.init(appointmentSwitch: 0, hour: 7, minutes: 30, days: [1,2,3,4,5])], detailLoaded: true, rawDetail: .object(["sceneId": .int(101)]))
            fake.scenes = [newWinter]
            await store.retrySceneReload()
            check(fake.updateSceneCount == 1, "retry reload did not save again")
            check(fake.fetchScenesCount >= 2, "retry reload fetched scenes")
            check(store.sceneReloadNotice == nil, "notice cleared after reload")
            check(store.scenes == [newWinter], "scenes refreshed")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = TravelScene(sceneId: 101, name: "冬日出行", sceneCode: "winter", appointmentSwitch: true, periodCount: 1, executeDuration: nil, startTime: nil, statusCode: 0, functions: [], periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])], detailLoaded: true, rawDetail: .object(["sceneId": .int(101)]))
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.updateShouldFail = true
            let out = await store.updateScene(.object(["sceneId": .int(101)]))
            check(out.failureMessage == "保存失败", "real save failure")
            check(store.scenes == [winter], "real save failure keeps scenes")
        }

        // MARK: M10 scene coordinator
        func makeScene(id: Int64, name: String, code: String?, appointmentOn: Bool, running: Bool = false, detailLoaded: Bool = true, periods: [TravelScenePeriod], raw: CarJSON? = nil) -> TravelScene {
            let resolvedRaw = raw ?? .object(["sceneId": .int(id)])
            return TravelScene(sceneId: id, name: name, sceneCode: code, appointmentSwitch: appointmentOn, periodCount: periods.count, executeDuration: nil, startTime: nil, statusCode: running ? 1 : 0, functions: [], periods: periods, detailLoaded: detailLoaded, rawDetail: detailLoaded ? resolvedRaw : nil)
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, periods: [])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).setEnabled(summer, enabled: true)
            check(!result.succeeded, "no periods fails")
            check(result.failed.contains(where: { $0.contains("没有预约时间") }), "no periods message")
            check(fake.updateSceneCount == 0, "no write when target invalid")
            check(store.scenes.first(where: { $0.sceneId == 101 })?.isAppointmentOn == true, "winter unchanged")
            check(store.isSceneActionBusy == false, "busy cleared")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = TravelScene(sceneId: 102, name: "夏日出行", sceneCode: "summer", appointmentSwitch: false, periodCount: 0, executeDuration: nil, startTime: nil, statusCode: 0, functions: [], periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1])], detailLoaded: false, rawDetail: nil)
            fake.scenes = [winter, summer]
            fake.fetchSceneDetailShouldFail = true
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).setEnabled(summer, enabled: true)
            check(!result.succeeded, "detail load fail")
            check(result.failed.contains(where: { $0.contains("读取夏日出行详情失败") }), "detail fail message")
            check(fake.updateSceneCount == 0, "no write on detail failure")
            check(store.scenes.first(where: { $0.sceneId == 101 })?.isAppointmentOn == true, "winter unchanged on detail failure")
            check(store.isSceneActionBusy == false, "busy cleared after detail failure")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            let custom = makeScene(id: 201, name: "露营模式", code: "camp", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 9, minutes: 0, days: [6,7])])
            fake.scenes = [winter, summer, custom]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).setEnabled(summer, enabled: true)
            check(result.succeeded, "enable summer succeeded")
            check(result.completed.contains("关闭冬日出行预约"), "closed winter")
            check(result.completed.contains("开启夏日出行预约"), "enabled summer")
            check(fake.updateSceneCount == 2, "only two writes")
            let ids = fake.updateDetails.compactMap { $0.objectValue?["sceneId"]?.intValue }
            check(ids == [101, 102], "only mutex pair updated")
            check(store.scenes.first(where: { $0.sceneId == 201 })?.isAppointmentOn == true, "custom untouched")
            check(store.isSceneActionBusy == false, "busy cleared after enable")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            let winterOff = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: false, periods: [.init(appointmentSwitch: 0, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            fake.updateSceneOutcomeQueue = [
                .success(.saved([winterOff, summer])),
                .failure(CarCloudError.business(code: 1, message: "保存失败"))
            ]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            // 第一步保存成功后，服务端实际状态应是 winter 已关闭；让重新读取能看到它。
            fake.scenes = [winterOff, summer]

            let result = await CarSceneCoordinator(store: store).setEnabled(summer, enabled: true)
            check(result.completed.contains("关闭冬日出行预约"), "first step completed")
            check(result.failed.contains("开启夏日出行预约失败"), "second step failed")
            check(fake.updateSceneCount == 2, "two writes attempted")
            check(fake.fetchScenesCount >= 2, "refreshed after cross-step failure")
            check(store.scenes.first(where: { $0.sceneId == 101 })?.isAppointmentOn == false, "winter stayed closed after refresh")
            check(store.scenes.first(where: { $0.sceneId == 102 })?.isAppointmentOn == false, "summer still off after failed enable")
            check(store.isSceneActionBusy == false, "busy cleared after failure")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: true, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).setEnabled(summer, enabled: true)
            check(result.succeeded, "running but appointment off can enable")
            check(result.completed.contains("开启夏日出行预约"), "enabled appointment")
            check(fake.updateSceneCount == 1, "single write")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).setEnabled(winter, enabled: false)
            check(result.succeeded, "disable appointment succeeded")
            check(result.completed.contains("关闭冬日出行预约"), "disabled target")
            check(fake.updateSceneCount == 1, "single disable write")
            let periods = fake.updateDetails.first?.objectValue?["periodList"]?.arrayValue
            check(periods?.count == 1, "disable payload has one period")
            check(periods?.first?.objectValue?["appointmentSwitch"]?.intValue == 0, "disable payload switch 0")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            let custom = makeScene(id: 201, name: "露营模式", code: "camp", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 9, minutes: 0, days: [6,7])])
            fake.scenes = [winter, summer, custom]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(result.succeeded, "runNow succeeded")
            check(result.completed.contains("关闭冬日出行"), "closed winter")
            check(result.completed.contains("执行夏日出行"), "executed summer")
            check(fake.closedSceneIds == [101], "only winter closed")
            check(fake.executedSceneIds == [102], "only summer executed")
            check(store.scenes.first(where: { $0.sceneId == 201 })?.isRunning == true, "custom running untouched")
            check(store.scenes.first(where: { $0.sceneId == 102 })?.isRunning == true, "summer running after execute")
        }

        // MARK: M14 runNow 关闭接口成功但刷新失败：中止切换，不执行目标
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.fetchScenesShouldFail = true

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "runNow aborted when reload fails after close")
            check(fake.closedSceneIds == [101], "winter closed before abort")
            check(fake.executedSceneIds.isEmpty, "target not executed when reload fails")
            check(!result.completed.contains("关闭冬日出行"), "刷新失败不算已确认关闭")
            check(result.failed.contains(where: { $0.contains("待核实") || $0.contains("状态未知") }), "reports unknown state")
            check(result.reloadMessage != nil, "reload message kept")
            check(store.isSceneActionBusy == false, "busy cleared after reload failure")
        }

        // MARK: M14 关闭接口成功但列表仍显示运行：中止切换，不执行目标
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .keepRunning

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "runNow aborted when winter still running")
            check(fake.closedSceneIds == [101], "winter close attempted once")
            check(fake.executedSceneIds.isEmpty, "target not executed while winter still running")
            check(result.failed.contains(where: { $0.contains("仍在运行") }), "reports still running")
            check(store.isSceneActionBusy == false, "busy cleared after still-running abort")
        }

        // MARK: M14 关闭后状态码缺失：中止切换，不执行目标
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .clearStatus

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "runNow aborted when status missing after close")
            check(fake.closedSceneIds == [101], "winter close attempted once when status missing")
            check(fake.executedSceneIds.isEmpty, "target not executed when status missing")
            check(!result.completed.contains("关闭冬日出行"), "missing status not treated as closed")
            check(result.failed.contains(where: { $0.contains("状态未知") || $0.contains("待核实") }), "reports unknown when status missing")
            check(store.isSceneActionBusy == false, "busy cleared after missing status abort")
        }

        // MARK: M14 关闭后未识别状态码：中止切换，不执行目标
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .setStatus(7)

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "runNow aborted when status unrecognized after close")
            check(fake.closedSceneIds == [101], "winter close attempted once when status unrecognized")
            check(fake.executedSceneIds.isEmpty, "target not executed when status unrecognized")
            check(!result.completed.contains("关闭冬日出行"), "unrecognized status not treated as closed")
            check(result.failed.contains(where: { $0.contains("状态未知") || $0.contains("待核实") }), "reports unknown when status unrecognized")
            check(store.isSceneActionBusy == false, "busy cleared after unrecognized status abort")
        }

        // MARK: M14 关闭后场景从列表消失：中止切换，不执行目标
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .removeScene

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "runNow aborted when scene missing after close")
            check(fake.closedSceneIds == [101], "winter close attempted once when scene missing")
            check(fake.executedSceneIds.isEmpty, "target not executed when scene missing")
            check(!result.completed.contains("关闭冬日出行"), "missing scene not treated as closed")
            check(result.failed.contains(where: { $0.contains("状态未知") || $0.contains("待核实") }), "reports unknown when scene missing")
            check(store.isSceneActionBusy == false, "busy cleared after missing scene abort")
        }

        // MARK: M14 对端初始状态未知（缺状态码 / 未识别码）：不关闭也不切换
        do {
            let fake = FakeCarService()
            fake.isMock = true
            var winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: false, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            winter.statusCode = nil
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "runNow aborted when opponent status missing")
            check(fake.closedSceneIds.isEmpty, "opponent with missing status not closed")
            check(fake.executedSceneIds.isEmpty, "target not executed when opponent status missing")
            check(result.failed.contains(where: { $0.contains("状态未知") }), "reports opponent unknown state")
            check(store.isSceneActionBusy == false, "busy cleared after opponent unknown abort")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            var winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: false, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            winter.statusCode = 7
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "runNow aborted when opponent status unrecognized")
            check(fake.closedSceneIds.isEmpty, "opponent with unrecognized status not closed")
            check(fake.executedSceneIds.isEmpty, "target not executed when opponent status unrecognized")
            check(result.failed.contains(where: { $0.contains("状态未知") }), "reports opponent unrecognized state")
            check(store.isSceneActionBusy == false, "busy cleared after opponent unrecognized abort")
        }

        // MARK: M14 CarStore.closeScene 单独关闭三态：仅明确已停止算关闭完成
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let out = await store.closeScene(winter)
            check(out == .stopped, "closeScene stopped outcome")
            check(store.scenes.first(where: { $0.sceneId == 101 })?.runState == .stopped, "scene stopped after close")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .keepRunning

            let out = await store.closeScene(winter)
            check(out == .running, "closeScene running outcome when still running")
            check(!out.isConfirmedStopped, "still running not confirmed stopped")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .clearStatus

            let out = await store.closeScene(winter)
            if case .unknown(_, let needsReload) = out {
                check(!needsReload, "missing status unknown no reload")
            } else {
                check(false, "missing status must be unknown")
            }
            check(!out.isConfirmedStopped, "missing status not confirmed stopped")
            check(out.needsReloadMessage == nil, "missing status no reload message")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .setStatus(7)

            let out = await store.closeScene(winter)
            if case .unknown(_, let needsReload) = out {
                check(!needsReload, "unrecognized status unknown no reload")
            } else {
                check(false, "unrecognized status must be unknown")
            }
            check(!out.isConfirmedStopped, "unrecognized status not confirmed stopped")
            check(out.needsReloadMessage == nil, "unrecognized status no reload message")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.closeEffect = .removeScene

            let out = await store.closeScene(winter)
            if case .unknown(_, let needsReload) = out {
                check(!needsReload, "missing scene unknown no reload")
            } else {
                check(false, "missing scene must be unknown")
            }
            check(!out.isConfirmedStopped, "missing scene not confirmed stopped")
            check(out.needsReloadMessage == nil, "missing scene no reload message")
        }

        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()
            fake.fetchScenesShouldFail = true

            let out = await store.closeScene(winter)
            check(!out.isConfirmedStopped, "refresh failure not confirmed stopped")
            check(out.needsReloadMessage != nil, "refresh failure keeps reload message")
            if case .unknown(_, let needsReload) = out {
                check(needsReload, "refresh failure needs reload")
            } else {
                check(false, "refresh failure must be unknown")
            }
        }

        // MARK: M15 互斥组键：明确编码优先，未知类型不猜
        do {
            let campNamedSummer = makeScene(id: 301, name: "夏季露营", code: "camp", appointmentOn: true, periods: [])
            let campNoCode = makeScene(id: 302, name: "夏季露营", code: nil, appointmentOn: true, periods: [])
            let summerByName = makeScene(id: 303, name: "夏日出行", code: nil, appointmentOn: true, periods: [])
            let winterByName = makeScene(id: 304, name: "冬日出行", code: nil, appointmentOn: true, periods: [])
            let winterAlias = makeScene(id: 305, name: "冬季出行", code: nil, appointmentOn: true, periods: [])
            let summerCustomCode = makeScene(id: 306, name: "夏日出行", code: "custom_code", appointmentOn: true, periods: [])
            let winterUpperCode = makeScene(id: 307, name: "自定义", code: "WINTER", appointmentOn: true, periods: [])
            let summerCode = makeScene(id: 308, name: "自定义", code: "summer", appointmentOn: true, periods: [])
            let winterCode = makeScene(id: 309, name: "自定义", code: "winter", appointmentOn: true, periods: [])

            check(CarSceneCoordinator.mutualGroupKey(for: campNamedSummer) == nil, "camp code not grouped despite summer name")
            check(CarSceneCoordinator.mutualGroupKey(for: campNoCode) == nil, "unknown no-code summer name not grouped")
            check(CarSceneCoordinator.mutualGroupKey(for: summerByName) == "summer", "canonical summer name grouped")
            check(CarSceneCoordinator.mutualGroupKey(for: winterByName) == "winter", "canonical winter name grouped")
            check(CarSceneCoordinator.mutualGroupKey(for: winterAlias) == "winter", "canonical winter alias grouped")
            check(CarSceneCoordinator.mutualGroupKey(for: summerCustomCode) == nil, "explicit other code overrides name")
            check(CarSceneCoordinator.mutualGroupKey(for: winterUpperCode) == "winter", "upper case winter code grouped")
            check(CarSceneCoordinator.mutualGroupKey(for: summerCode) == "summer", "summer code grouped")

            check(!CarSceneCoordinator.isMutuallyExclusive(winterCode, campNamedSummer), "winter not mutex with camp named summer")
            check(!CarSceneCoordinator.isMutuallyExclusive(winterCode, campNoCode), "winter not mutex with unknown no-code summer name")
            check(CarSceneCoordinator.isMutuallyExclusive(winterCode, summerCode), "winter mutex with summer code")
            check(CarSceneCoordinator.isMutuallyExclusive(winterByName, summerByName), "winter mutex with summer by canonical names")
        }

        // MARK: M15 setEnabled 不误关明确其他编码的“夏季露营”
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: false, periods: [.init(appointmentSwitch: 0, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let camp = makeScene(id: 301, name: "夏季露营", code: "camp", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 9, minutes: 0, days: [6,7])])
            fake.scenes = [winter, camp]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).setEnabled(winter, enabled: true)
            check(result.succeeded, "enable winter succeeded")
            check(fake.updateSceneCount == 1, "only winter written")
            let ids = fake.updateDetails.compactMap { $0.objectValue?["sceneId"]?.intValue }
            check(ids == [101], "camp named summer not written")
            check(store.scenes.first(where: { $0.sceneId == 301 })?.isAppointmentOn == true, "camp stays enabled")
        }

        // MARK: M15 runNow 不关闭明确其他编码的“夏季露营”
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let camp = makeScene(id: 301, name: "夏季露营", code: "camp", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 9, minutes: 0, days: [6,7])])
            fake.scenes = [winter, camp]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(winter)
            check(result.succeeded, "runNow winter succeeded")
            check(fake.closedSceneIds.isEmpty, "camp named summer not closed")
            check(fake.executedSceneIds == [101], "only winter executed")
            check(store.scenes.first(where: { $0.sceneId == 301 })?.isRunning == true, "camp still running")
        }

        // MARK: M15 updatePeriods 启用时段触发互斥：先关对端再写目标
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).updatePeriods(summer, periods: [.init(appointmentSwitch: 1, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            check(result.succeeded, "updatePeriods enabling succeeded")
            check(fake.updateSceneCount == 2, "winter disabled then summer saved")
            let ids = fake.updateDetails.compactMap { $0.objectValue?["sceneId"]?.intValue }
            check(ids == [101, 102], "opponent closed before target")
            let winterSwitch = fake.updateDetails.first?.objectValue?["periodList"]?.arrayValue?.first?.objectValue?["appointmentSwitch"]?.intValue
            check(winterSwitch == 0, "winter payload disabled")
            let summerSwitch = fake.updateDetails.last?.objectValue?["periodList"]?.arrayValue?.first?.objectValue?["appointmentSwitch"]?.intValue
            check(summerSwitch == 1, "summer payload enabled")
            check(result.completed.contains("关闭冬日出行预约"), "closed winter appointment")
            check(result.completed.contains("保存夏日出行预约"), "saved summer periods")
            check(store.isSceneActionBusy == false, "busy cleared after updatePeriods")
        }

        // MARK: M15 updatePeriods 全停用不关闭对端
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: true, periods: [.init(appointmentSwitch: 1, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).updatePeriods(summer, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            check(result.succeeded, "disable period succeeded")
            check(fake.updateSceneCount == 1, "only target written when disabling")
            let ids = fake.updateDetails.compactMap { $0.objectValue?["sceneId"]?.intValue }
            check(ids == [102], "winter not written")
            check(store.scenes.first(where: { $0.sceneId == 101 })?.isAppointmentOn == true, "winter stays enabled")
        }

        // MARK: M15 updatePeriods 无效内容零写入
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, periods: [])
            fake.scenes = [summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let tooMany: [TravelScenePeriod] = (0..<4).map { index in
                TravelScenePeriod(appointmentSwitch: 1, hour: 7 + index, minutes: 0, days: [1])
            }
            let result = await CarSceneCoordinator(store: store).updatePeriods(summer, periods: tooMany)
            check(!result.succeeded, "too many periods rejected")
            check(fake.updateSceneCount == 0, "no write when periods invalid")
            check(store.isSceneActionBusy == false, "busy cleared after invalid periods")
        }

        // MARK: M17 runNow 目标缺状态码且对端运行中：零关闭零执行，只提示状态未知
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            var summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            summer.statusCode = nil
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "target missing status aborts runNow")
            check(fake.closedSceneIds.isEmpty, "opponent not closed when target status missing")
            check(fake.executedSceneIds.isEmpty, "target not executed when target status missing")
            check(result.failed.contains(where: { $0.contains("状态未知") && $0.contains("刷新") }), "reports target unknown and refresh")
            check(result.completed.isEmpty, "nothing completed when target status missing")
            check(store.isSceneActionBusy == false, "busy cleared after target missing status abort")
        }

        // MARK: M17 runNow 目标未识别状态码且对端运行中：零关闭零执行，只提示状态未知
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            var summer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            summer.statusCode = 7
            fake.scenes = [winter, summer]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(summer)
            check(!result.succeeded, "target unrecognized status aborts runNow")
            check(fake.closedSceneIds.isEmpty, "opponent not closed when target status unrecognized")
            check(fake.executedSceneIds.isEmpty, "target not executed when target status unrecognized")
            check(result.failed.contains(where: { $0.contains("状态未知") && $0.contains("刷新") }), "reports target unrecognized status and refresh")
            check(result.completed.isEmpty, "nothing completed when target status unrecognized")
            check(store.isSceneActionBusy == false, "busy cleared after target unrecognized status abort")
        }

        // MARK: M17 runNow 目标不在最新列表：零关闭零执行，只提示刷新
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winter = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let staleSummer = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winter]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(staleSummer)
            check(!result.succeeded, "missing target aborts runNow")
            check(fake.closedSceneIds.isEmpty, "opponent not closed when target missing from list")
            check(fake.executedSceneIds.isEmpty, "target not executed when missing from list")
            check(result.failed.contains(where: { $0.contains("不在场景列表") && $0.contains("刷新") }), "reports target missing from list and refresh")
            check(result.completed.isEmpty, "nothing completed when target missing from list")
            check(store.isSceneActionBusy == false, "busy cleared after target missing abort")
        }

        // MARK: M17 runNow 目标自身运行中：不重复执行，不关闭对端
        do {
            let fake = FakeCarService()
            fake.isMock = true
            let winterRunning = makeScene(id: 101, name: "冬日出行", code: "winter", appointmentOn: true, running: true, periods: [.init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1,2,3,4,5])])
            let summerStopped = makeScene(id: 102, name: "夏日出行", code: "summer", appointmentOn: false, running: false, periods: [.init(appointmentSwitch: 0, hour: 8, minutes: 0, days: [1,2,3,4,5])])
            fake.scenes = [winterRunning, summerStopped]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            _ = await store.refreshScenes()

            let result = await CarSceneCoordinator(store: store).runNow(winterRunning)
            check(!result.succeeded, "running target aborts runNow")
            check(fake.closedSceneIds.isEmpty, "opponent not closed when target running")
            check(fake.executedSceneIds.isEmpty, "running target not executed again")
            check(result.failed.contains(where: { $0.contains("正在运行") }), "reports target already running")
            check(result.completed.isEmpty, "nothing completed when target running")
            check(store.isSceneActionBusy == false, "busy cleared after running target abort")
        }

        // MARK: M13 首次加载与读取失败时充电状态保持未知
        do {
            let fake = FakeCarService()
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test")
            check(store.snapshot.charging == nil, "first load charging unknown")
            check(store.snapshot.chargingStateLabel == "充电状态未知", "first load charging label unknown")

            fake.fetchSnapshotPlan = [(delayNanoseconds: 0, result: .failure(CarCloudError.transport("x")))]
            await store.refreshSnapshot(showSpinner: false)
            check(store.lastError == "网络连接失败", "snapshot refresh failure recorded")
            check(store.snapshot.charging == nil, "refresh failure keeps charging unknown")
            check(store.snapshot.chargingStateLabel == "充电状态未知", "refresh failure keeps charging label unknown")
        }

        // MARK: 0.101 前台自动刷新车况
        do {
            let fake = FakeCarService()
            fake.isMock = true
            var onlineSnap = CarSnapshot()
            onlineSnap.vehicle.online = true
            var offlineSnap = CarSnapshot()
            offlineSnap.vehicle.online = false
            fake.snapshot = offlineSnap
            fake.fetchSnapshotPlan = [(delayNanoseconds: 0, result: .success(onlineSnap))]
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", vehicleKey: "VIN-A")

            await store.refreshSnapshot(showSpinner: false)
            check(store.snapshot.vehicle.online == true, "0.101 initial snapshot online")

            let before = fake.fetchSnapshotCount
            let task = Task { await store.runActiveSnapshotRefresh(intervalNanoseconds: 20_000_000) }
            try? await Task.sleep(nanoseconds: 100_000_000)
            task.cancel()
            await task.value

            check(fake.fetchSnapshotCount > before, "0.101 active refresh loop fetches snapshot")
            check(store.snapshot.vehicle.online == false, "0.101 active refresh loop updates to offline snapshot")
        }

        // MARK: 0.102 内置已确认候选默认启用（探测档位优先）
        do {
            final class EmptyProfiles: CommandProfileStoring {
                var map: [String: ConfirmedCommandProfile] = [:]
                func profile(forContractType type: String) -> ConfirmedCommandProfile? { map[type] }
                func save(_ profile: ConfirmedCommandProfile) { map[profile.contractType] = profile }
                func removeAll() { map.removeAll() }
            }
            let empty = EmptyProfiles()
            check(CloudCommandResolver(store: empty).resolve(.climatePower(on: true)) == nil, "0.102 default resolver still requires profile")
            let builtIn = CloudCommandResolver(store: empty, allowsBuiltInDefaults: true)
            check(builtIn.resolve(.climatePower(on: true)) != nil, "0.102 built-in default resolves verified command")
            check(builtIn.resolve(.lock(locked: true)) != nil, "0.102 built-in default resolves lock")
            check(builtIn.resolve(.sunShade(open: true)) == nil, "0.102 sunShade stays disabled without profile")
            check(builtIn.resolve(.frontDefrost(on: true)) == nil, "0.102 frontDefrost stays disabled")
            check(CloudCommandTable.builtInVerifiedCandidateIndex(for: .sunShade(open: true)) == nil, "0.102 sunShade not built-in verified")
            check(CloudCommandTable.builtInVerifiedCandidateIndex(for: .frontDefrost(on: true)) == nil, "0.102 frontDefrost not built-in verified")
            let mine = EmptyProfiles()
            mine.save(ConfirmedCommandProfile(contractType: "climate.setPower", commandType: "acSwitch",
                                              candidateIndex: 1, confirmedAt: Date(), note: "test"))
            let overridden = CloudCommandResolver(store: mine, allowsBuiltInDefaults: true).resolve(.climatePower(on: true))
            check(overridden?.application == CloudCommandTable.candidates(for: .climatePower(on: true))[1].application, "0.102 confirmed profile overrides built-in")
        }

        // MARK: 0.102 充电指令走独立服务并共用指令门禁
        do {
            let fake = FakeCarService()
            fake.isMock = true
            fake.chargePollOutcomes["chg-1"] = [.pending, .confirmed(detail: "ok")]
            let limits = CommandRunPolicy.Limits(pollInterval: 0.02, pollTimeout: 1.0, cooldown: 0.05, highRiskCooldown: 0.05)
            let store = CarStore(service: fake, keyBridge: FakeKeyBridge(), clientId: "test", policy: CommandRunPolicy(limits: limits))

            let adm = store.sendCharge(.start)
            check(adm.isAccepted, "0.102 charge command accepted")
            check(store.isCommandBusy == true, "0.102 busy while charge command runs")
            let busy = store.sendCharge(.stop)
            check(!busy.isAccepted, "0.102 second charge command rejected while busy")
            let done = await waitUntil { store.lastOperation?.status == .confirmed && !store.isCommandBusy }
            check(done, "0.102 charge command confirmed")
            check(fake.chargeSubmitCount == 1, "0.102 charge submitted once")
            check(fake.submitCount == 0, "0.102 charge command did not use standard command submit")
            check(fake.chargeSubmittedContractTypes == [CarChargeCommand.start.contractType], "0.102 charge contract type passed")
            check(store.lastOperation?.label == CarChargeCommand.start.label, "0.102 charge label kept")
            check(store.needsReview == false, "0.102 no review after confirmed charge")
        }

        // MARK: 0.105 预约时间 HHmm 格式
        do {
            let onAt = CarChargeCommand.reserveOnAt(start: "00:01", end: "08:00").application
            check(onAt["startTime"] == .string("0001"), "reserveOnAt startTime HHmm")
            check(onAt["endTime"] == .string("0800"), "reserveOnAt endTime HHmm")

            let setAt = CarChargeCommand.reserveSetAt(start: "22:00", end: "08:00").application
            check(setAt["actionType"] == .int(2), "reserveSetAt actionType 2")
            check(setAt["prepareStatus"] == .int(1), "reserveSetAt prepareStatus 1")
            check(setAt["startTime"] == .string("2200"), "reserveSetAt startTime 2200")
            check(setAt["endTime"] == .string("0800"), "reserveSetAt endTime 0800")

            let offAt = CarChargeCommand.reserveOffAt(start: "00:00", end: "07:59").application
            check(offAt["prepareStatus"] == .int(0), "reserveOffAt prepareStatus 0")
            check(offAt["startTime"] == .string("0000"), "reserveOffAt startTime 0000")
            check(offAt["endTime"] == .string("0759"), "reserveOffAt endTime 0759")

            let on = CarChargeCommand.reserveOn.application
            check(on["startTime"] == .string("0000"), "reserveOn startTime 0000")
            check(on["endTime"] == .string("0759"), "reserveOn endTime 0759")

            check(CarChargeCommand.wireTime("8:05") == "0805", "wireTime 8:05 -> 0805")
            check(CarChargeCommand.wireTime("0001") == "0001", "wireTime 0001 passthrough")
        }

        print("CarStore 检查通过 \(count) 项")
    }
}
