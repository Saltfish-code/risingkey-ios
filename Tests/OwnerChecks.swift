import Foundation

@MainActor
private final class VendorFixture: OwnerService {
    let session = UUID(), a = UUID(), b = UUID(), foreign = UUID()
    var wrongKey = false
    var revoked = false
    var permitted = true
    var onBind: (() -> Void)?
    var onLogin: (() -> Void)?
    var invalidTime = false
    func signOut() {}
    func signInWithVendorUI() async throws -> OwnerGrant {
        onLogin?()
        return OwnerGrant(session: session, expiresAt: Date().addingTimeInterval(invalidTime ? -1 : 120))
    }
    func vehicles(for owner: OwnerGrant) async throws -> [VehicleGrant] {
        [VehicleGrant(session: session, vehicle: a, permitted: permitted),
         VehicleGrant(session: session, vehicle: b, permitted: permitted),
         VehicleGrant(session: UUID(), vehicle: foreign, permitted: true),
         VehicleGrant(session: session, vehicle: UUID(), permitted: false)]
    }
    func bindThisPhone(owner: OwnerGrant, vehicle: VehicleGrant) async throws -> KeyGrant {
        onBind?()
        return KeyGrant(session: session, vehicle: wrongKey ? foreign : vehicle.vehicle,
                        expiresAt: Date().addingTimeInterval(60), passiveAllowed: !revoked)
    }
}

@MainActor
func checkOwnerAccess() async {
    let empty = OwnerAccess()
    await empty.signIn()
    precondition(empty.stage == .unavailable)
    let sdk = VendorFixture()
    let access = OwnerAccess(service: sdk)
    // Only the foreign session has permission. No local vehicle can be bound.
    sdk.permitted = false
    sdk.onBind = { preconditionFailure("Unexpected binding without permission") }
    await access.signIn()
    precondition(access.stage == .denied && access.vehicles.isEmpty)
    await access.choose(sdk.a)
    precondition(access.stage == .denied && !access.hasGrant(for: sdk.a))
    sdk.onBind = nil
    sdk.permitted = true
    await access.signIn()
    precondition(access.stage == .choosing && access.vehicles.count == 2 && !access.hasGrant(for: sdk.a))
    await access.choose(sdk.a)
    precondition(access.hasGrant(for: sdk.a) && !access.hasGrant(for: sdk.b))
    await access.choose(sdk.b)
    precondition(!access.hasGrant(for: sdk.a) && access.hasGrant(for: sdk.b))
    precondition(!access.hasGrant(for: sdk.b, now: Date().addingTimeInterval(90)) && access.stage == .expired)
    await access.signIn()
    await access.choose(sdk.foreign)
    precondition(access.stage == .denied)
    sdk.revoked = true
    await access.signIn()
    await access.choose(sdk.a)
    precondition(access.stage == .denied)
    sdk.revoked = false
    sdk.wrongKey = true
    await access.signIn()
    await access.choose(sdk.a)
    precondition(access.stage == .denied)
    sdk.wrongKey = false
    sdk.onBind = { access.clear() }
    await access.signIn()
    await access.choose(sdk.a)
    precondition(access.stage == .signedOut && access.vehicles.isEmpty)
    sdk.onBind = nil
    sdk.invalidTime = true
    await access.signIn()
    precondition(access.stage == .expired)
    sdk.onLogin = { access.clear() }
    await access.signIn()
    precondition(access.stage == .signedOut)
    sdk.onLogin = nil
    print("Owner session isolation checks passed")
}
