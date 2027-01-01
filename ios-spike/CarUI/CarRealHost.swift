import SwiftUI

/// 新版车控界面（真实数据）宿主：复用旧界面 Keychain 里已保存的短信登录会话与无感引擎。
/// 安装升级后不需要重新登录：SessionVault 里的会话由 PresenceModel 恢复，云端只读/场景走真实 TSP 接口；
/// 车控指令只有「车控联调」确认过的档位才会发送，否则在 CarStore 里被拦下提示尚未验证。
/// 没有会话时退回本地演示数据并给出提示，不影响旧界面继续使用。
@MainActor
struct CarRealHost: View {
    @StateObject private var store: CarStore
    @StateObject private var appearance: AppearanceStore
    @StateObject private var account: AccountStore
    @StateObject private var probeRunner: ProbeRunner

    init() {
        let model = PresenceModel.shared
        let runner = ProbeRunner()
        if let session = CarSession.restoreCloud(preferredVin: model.normalizedVIN) {
            let service = CloudCarService(client: session.client, vin: session.vin)
            _store = StateObject(wrappedValue: CarStore(service: service,
                                                        keyBridge: PresenceVehicleKeyBridge(model: model),
                                                        resolver: CloudCommandResolver(store: UserDefaultsCommandProfileStore()),
                                                        clientId: session.clientId))
            runner.configure(client: session.client, vin: session.vin, clientId: session.clientId)
        } else {
            _store = StateObject(wrappedValue: CarStore(service: MockCarService(preset: .locked),
                                                        keyBridge: PreviewVehicleKeyBridge(), resolver: nil,
                                                        clientId: "preview"))
        }
        _probeRunner = StateObject(wrappedValue: runner)
        _appearance = StateObject(wrappedValue: AppearanceStore())
        _account = StateObject(wrappedValue: AccountStore(service: PresenceAccountService(model: model)))
    }

    var body: some View {
        CarRootView(probeRunner: probeRunner)
            .environmentObject(store)
            .environmentObject(appearance)
            .environmentObject(account)
    }
}
