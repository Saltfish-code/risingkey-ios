import SwiftUI

/// 从旧界面打开新版车控界面预览时使用的装配：全部用本地替身数据，不发网络或蓝牙。
struct CarPreviewHost: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store: CarStore
    @StateObject private var appearance: AppearanceStore
    @StateObject private var account: AccountStore

    @MainActor
    init(preset: MockPreset = .locked) {
        let service = MockCarService(preset: preset)
        let bridge = PreviewVehicleKeyBridge(state: VehicleKeyState(
            bleState: .authenticated, connected: true, passiveArmed: true, passiveActive: true,
            sensitivity: .normal, lastAuthAt: Date(), keyStatus: .active,
            validUntil: "长期有效", keyIdMasked: "••••9926", healthLabel: "正常"))
        _store = StateObject(wrappedValue: CarStore(service: service, keyBridge: bridge, resolver: nil, clientId: "preview"))
        _appearance = StateObject(wrappedValue: AppearanceStore())
        _account = StateObject(wrappedValue: AccountStore(service: MockAccountService()))
    }

    var body: some View {
        CarRootView(onExit: { dismiss() })
            .environmentObject(store)
            .environmentObject(appearance)
            .environmentObject(account)
    }
}
