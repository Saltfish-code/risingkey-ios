import Foundation

@MainActor
private final class TestProvider: PassiveEntryProvider {
    var allowed = true
    var mismatch = false
    var occupied: Bool? = false
    var writes = 0
    var now: Double { ProcessInfo.processInfo.systemUptime }
    func authorize(_ request: EntryRequest) async throws -> EntryPermit {
        EntryPermit(request: request, issued: now, expires: now + 5, authenticated: allowed,
                    vehicleAllowsPassiveAction: true, parked: true, doorsClosed: true,
                    occupied: occupied, locked: request.action == .unlock)
    }
    func performAndReadBack(_ permit: EntryPermit) async throws -> EntryConfirmation {
        writes += 1
        try await Task.sleep(nanoseconds: 1_000_000)
        return EntryConfirmation(requestID: mismatch ? UUID() : permit.request.id, target: permit.request.target,
                                 observed: now, locked: permit.request.action == .lock)
    }
}

@main
struct EntryChecks {
    @MainActor static func main() async {
        let target = UUID()
        func request(_ action: EntryRequest.Action, age: Double = 0) -> EntryRequest {
            EntryRequest(id: UUID(), target: target, action: action, time: ProcessInfo.processInfo.systemUptime - age)
        }
        let mock = TestProvider()
        let absent = await EntryCoordinator().handle(request(.unlock))
        precondition(absent == .unavailable)
        mock.allowed = false
        let invalid = await EntryCoordinator(provider: mock).handle(request(.unlock))
        precondition(invalid == .denied)
        mock.allowed = true
        mock.occupied = nil
        let unknown = await EntryCoordinator(provider: mock).handle(request(.lock))
        precondition(unknown == .unsafe)
        mock.occupied = true
        let occupied = await EntryCoordinator(provider: mock).handle(request(.lock))
        precondition(occupied == .unsafe)
        mock.occupied = false
        let old = await EntryCoordinator(provider: mock).handle(request(.unlock, age: 8))
        precondition(old == .stale && mock.writes == 0)
        for action in [EntryRequest.Action.unlock, .lock] {
            let coordinator = EntryCoordinator(provider: mock)
            let result = await coordinator.handle(request(action))
            let duplicate = await coordinator.handle(request(action))
            precondition(result == .confirmed && duplicate == .duplicate)
        }
        mock.mismatch = true
        let wrong = await EntryCoordinator(provider: mock).handle(request(.lock))
        precondition(wrong == .uncertain && mock.writes == 3)
        print("Authorized entry coordinator mock checks passed")
    }
}
