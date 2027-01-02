import SwiftUI
import Combine

/// 新版车控界面（真实数据）宿主：复用旧界面 Keychain 里已保存的短信登录会话与无感引擎。
/// 没有可用会话/车辆时显示明确错误，不回退模拟数据。
@MainActor
final class CarRealHostModel: ObservableObject {
    let appearance = AppearanceStore()
    let account: AccountStore
    let probeRunner = ProbeRunner()

    private let model: PresenceModel
    @Published private(set) var store: CarStore?
    @Published private(set) var failure: String?
    @Published private(set) var failureTitle: String?

    init(model: PresenceModel = .shared) {
        self.model = model
        self.account = AccountStore(service: PresenceAccountService(model: model))
        reload()
    }

    func reload() {
        guard model.stage == .ready else {
            failureTitle = "无法读取真实数据"
            failure = "尚未完成短信登录。请返回旧界面「我的 → 短信登录」完成登录后再试。"
            store = nil
            probeRunner.configure(client: nil, vin: "", clientId: "")
            return
        }

        let vin = model.normalizedVIN
        guard vin.count == 17 else {
            failureTitle = "没有可用车辆"
            failure = "已登录但还没有选定车辆（VIN）。请返回旧界面选择车辆，或在登录页选择车辆后再试。"
            store = nil
            probeRunner.configure(client: nil, vin: "", clientId: "")
            return
        }

        guard let session = CarSession.restoreCloud(preferredVin: vin), session.vin.count == 17 else {
            failureTitle = "无法读取登录会话"
            failure = "登录凭证缺失或已失效。请返回旧界面重新用短信验证码登录后再试。"
            store = nil
            probeRunner.configure(client: nil, vin: "", clientId: "")
            return
        }

        let service = CloudCarService(client: session.client, vin: session.vin)
        let newStore = CarStore(service: service,
                                keyBridge: PresenceVehicleKeyBridge(model: model),
                                resolver: CloudCommandResolver(store: UserDefaultsCommandProfileStore(), allowsBuiltInDefaults: true),
                                clientId: session.clientId,
                                vehicleKey: session.vin)
        probeRunner.configure(client: session.client, vin: session.vin, clientId: session.clientId)
        store = newStore
        failure = nil
        failureTitle = nil
    }
}

@MainActor
struct CarRealHost: View {
    @StateObject private var host = CarRealHostModel()
    @ObservedObject private var presence = PresenceModel.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let scheme = host.appearance.preferredScheme()
        let palette = CarPalette.of(scheme)
        Group {
            if let store = host.store {
                CarRootView(probeRunner: host.probeRunner, onExit: { dismiss() })
                    .environmentObject(store)
                    .environmentObject(host.appearance)
                    .environmentObject(host.account)
            } else {
                CarSessionErrorView(
                    title: host.failureTitle ?? "无法读取真实数据",
                    message: host.failure ?? "请稍后重试",
                    onRetry: { host.reload() },
                    onBack: { dismiss() },
                    backTitle: "返回"
                )
            }
        }
        .environment(\.carPalette, palette)
        .preferredColorScheme(scheme)
        .onAppear { host.reload() }
        .onChange(of: presence.stage) { _, _ in host.reload() }
        .onChange(of: presence.vin) { _, _ in host.reload() }
    }
}
