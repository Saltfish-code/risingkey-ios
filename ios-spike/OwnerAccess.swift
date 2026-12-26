import Foundation
import Combine

/// Only opaque, session-scoped handles belong here. Vendor UI owns SMS and human verification.
/// Never accept an account, vehicle ID or key from a BLE name or an imported status file.
struct OwnerGrant: Equatable {
    let session: UUID
    let expiresAt: Date
}
struct VehicleGrant: Equatable {
    let session: UUID
    let vehicle: UUID
    let permitted: Bool
    var label: String = ""
}
struct KeyGrant: Equatable {
    let session: UUID
    let vehicle: UUID
    let expiresAt: Date
    let passiveAllowed: Bool
}

@MainActor
protocol OwnerService: AnyObject {
    func signInWithVendorUI() async throws -> OwnerGrant
    func vehicles(for owner: OwnerGrant) async throws -> [VehicleGrant]
    func bindThisPhone(owner: OwnerGrant, vehicle: VehicleGrant) async throws -> KeyGrant
    func signOut()
}

@MainActor
final class OwnerAccess: ObservableObject {
    enum Stage: Equatable {
        case unavailable, signedOut, signingIn, choosing, binding, ready, expired, denied
    }
    private let service: OwnerService?
    private var revision = UUID()
    private var owner: OwnerGrant?
    private var key: KeyGrant?
    private(set) var vehicles: [VehicleGrant] = []
    @Published private(set) var stage: Stage
    init(service: OwnerService? = nil) {
        self.service = service
        stage = service == nil ? .unavailable : .signedOut
    }

    func clear(_ reason: Stage = .signedOut) {
        revision = UUID()
        key = nil
        owner = nil
        vehicles = []
        stage = service == nil ? .unavailable : reason
        service?.signOut()
    }

    func signIn() async {
        guard let service, stage != .signingIn, stage != .binding else { return }
        clear()
        let attempt = revision
        stage = .signingIn
        do {
            let grant = try await service.signInWithVendorUI()
            guard revision == attempt else { return }
            guard !Task.isCancelled, grant.expiresAt > Date() else { clear(.expired); return }
            let list = try await service.vehicles(for: grant)
            guard revision == attempt else { return }
            guard !Task.isCancelled, grant.expiresAt > Date() else { clear(.expired); return }
            let eligible = list.filter { $0.session == grant.session && $0.permitted }
            guard !eligible.isEmpty, Set(eligible.map(\.vehicle)).count == eligible.count else {
                clear(.denied); return
            }
            owner = grant
            vehicles = eligible
            stage = .choosing
        } catch { if revision == attempt { clear(.denied) } }
    }

    func choose(_ id: UUID) async {
        guard let service, let owner, stage == .choosing || stage == .ready else { return }
        key = nil
        guard owner.expiresAt > Date() else { clear(.expired); return }
        guard let car = vehicles.first(where: { $0.vehicle == id && $0.session == owner.session }) else {
            clear(.denied); return
        }
        let attempt = revision
        stage = .binding
        do {
            let result = try await service.bindThisPhone(owner: owner, vehicle: car)
            guard revision == attempt else { return }
            guard !Task.isCancelled, owner.expiresAt > Date(), result.expiresAt > Date() else {
                clear(.expired); return
            }
            guard result.session == owner.session, result.vehicle == id, result.passiveAllowed else {
                clear(.denied); return
            }
            key = result
            stage = .ready
        } catch { if revision == attempt { clear(.denied) } }
    }

    func validateCurrent() {
        if let key { _ = hasGrant(for: key.vehicle) }
        else if let owner, owner.expiresAt <= Date() { clear(.expired) }
    }

    func hasGrant(for vehicle: UUID, now: Date = Date()) -> Bool {
        guard stage == .ready, let owner, let key else { return false }
        guard now < min(owner.expiresAt, key.expiresAt) else { clear(.expired); return false }
        return key.vehicle == vehicle && key.session == owner.session && key.passiveAllowed
    }
}
