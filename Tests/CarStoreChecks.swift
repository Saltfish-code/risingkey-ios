import Foundation

@MainActor
final class FakeCarService: CarServicing {
    var isMock: Bool = true
    var snapshot: CarSnapshot = CarSnapshot()
    var scenes: [TravelScene] = []
    var trips: TripsPayload = .empty

    var submitCount = 0
    var submittedCommands: [CarCommand] = []
    var submitResults: [CloudSubmitResult] = []
    var pollOutcomes: [String: [CommandRunPolicy.Outcome]] = [:]
    var pollDelayNanoseconds: UInt64 = 0
    var submitDelayNanoseconds: UInt64 = 0

    var fetchSnapshotPlan: [(delayNanoseconds: UInt64, result: Result<CarSnapshot, CarCloudError>)] = []

    var sceneExecuteDelayNanoseconds: UInt64 = 0
    var sceneCloseDelayNanoseconds: UInt64 = 0
    var sceneUpdateDelayNanoseconds: UInt64 = 0
    var executeSceneCount = 0
    var closeSceneCount = 0
    var updateSceneCount = 0
    var updateSceneResult: [TravelScene]?
    var updateShouldFail = false

    func fetchSnapshot() async throws -> CarSnapshot {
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
    func fetchScenes() async throws -> [TravelScene] { scenes }
    func fetchSceneDetail(_ scene: TravelScene) async throws -> TravelScene { scene }
    func executeScene(_ scene: TravelScene) async throws {
        executeSceneCount += 1
        if sceneExecuteDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: sceneExecuteDelayNanoseconds)
        }
    }
    func closeScene(_ scene: TravelScene) async throws {
        closeSceneCount += 1
        if sceneCloseDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: sceneCloseDelayNanoseconds)
        }
    }
    func updateScene(_ detail: CarJSON) async throws -> [TravelScene] {
        updateSceneCount += 1
        if sceneUpdateDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: sceneUpdateDelayNanoseconds)
        }
        if updateShouldFail {
            throw CarCloudError.business(code: 1, message: "保存失败")
        }
        return updateSceneResult ?? scenes
    }

    func submitCloudCommand(_ resolved: ResolvedCloudCommand, clientId: String) async throws -> CloudSubmitResult {
        if submitDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: submitDelayNanoseconds)
        }
        submitCount += 1
        if let command = command(for: resolved.contractType) {
            submittedCommands.append(command)
        }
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

    private func command(for contractType: String) -> CarCommand? {
        switch contractType {
        case "climate.setPower":
            return nil
        case "climate.setTemperature":
            return nil
        default:
            return nil
        }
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
            check(ok2 == false, "second update rejected")
            check(fake.updateSceneCount == 1, "only first update submitted")
            let ok1 = await u1.value
            check(ok1 == true, "first update finished")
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
            check(ok == false, "failed update returns false")
            check(store.scenes == before, "failed update keeps old scenes")
            check(store.isSavingScene == false, "saving cleared after failure")
        }
        print("CarStore 检查通过 \(count) 项")
    }
}
