import SwiftUI
import Combine

/// 新版车控正式根模型：根据 PresenceModel 的登录/VIN 状态动态切换真实/预览 store。
@MainActor
final class CarHostModel: ObservableObject {
    let appearance = AppearanceStore()
    let account: AccountStore
    let probeRunner = ProbeRunner()

    @Published private(set) var store: CarStore
    @Published private(set) var sessionGeneration = 0
    @Published private(set) var isRealSession = false
    @Published private(set) var sessionError: String?

    let model: PresenceModel
    private var cancellables = Set<AnyCancellable>()
    private var lastSignature: String?

    init(model: PresenceModel? = nil) {
        let target = model ?? PresenceModel.shared
        self.model = target
        self.account = AccountStore(service: PresenceAccountService(model: target))
        self.store = CarHostModel.makeMockStore()
        self.isRealSession = false
        self.lastSignature = "mock"

        Publishers.CombineLatest(target.$stage, target.$vin)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor in self?.rebuildIfNeeded() }
            }
            .store(in: &cancellables)

        rebuildIfNeeded()
    }

    func rebuildIfNeeded() {
        account.refreshProfile()

        let ready = (model.stage == .ready)
        let normalizedVin = model.normalizedVIN

        if ready, normalizedVin.count == 17 {
            if let restored = CarSession.restoreCloud(preferredVin: normalizedVin), restored.vin.count == 17 {
                sessionError = nil
                let signature = "real|\(restored.clientId)|\(restored.vin)"
                guard signature != lastSignature else { return }
                let service = CloudCarService(client: restored.client, vin: restored.vin)
                let newStore = CarStore(service: service,
                                        keyBridge: PresenceVehicleKeyBridge(model: model),
                                        resolver: CloudCommandResolver(store: UserDefaultsCommandProfileStore(), allowsBuiltInDefaults: true),
                                        clientId: restored.clientId,
                                        vehicleKey: restored.vin)
                probeRunner.configure(client: restored.client, vin: restored.vin, clientId: restored.clientId)
                store = newStore
                isRealSession = true
                lastSignature = signature
                sessionGeneration += 1
                return
            } else {
                sessionError = "无法读取登录会话：登录凭证缺失或已失效，请重新登录后再试。"
                // fall through to mock-hidden state below
            }
        } else {
            sessionError = nil
        }

        let signature = "mock"
        guard signature != lastSignature else {
            if !ready { account.refreshProfile() }
            return
        }
        probeRunner.configure(client: nil, vin: "", clientId: "")
        store = CarHostModel.makeMockStore()
        isRealSession = false
        lastSignature = signature
        sessionGeneration += 1
    }

    private static func makeMockStore() -> CarStore {
        CarStore(service: MockCarService(preset: .locked),
                 keyBridge: PreviewVehicleKeyBridge(),
                 resolver: nil,
                 clientId: "preview")
    }
}

/// 正式 App 根：未登录/未选车时显示登录门禁；登录并选定车辆后进入新版车控。
struct CarAppRoot: View {
    @StateObject private var host = CarHostModel()
    @ObservedObject private var model: PresenceModel = PresenceModel.shared
    @ObservedObject private var shortcuts = GarageShortcuts.shared
    @StateObject private var legacySession = R7Session()
    @Environment(\.scenePhase) private var phase
    @State private var showLegacyForShortcut = false

    var body: some View {
        let scheme = host.appearance.preferredScheme()
        let palette = CarPalette.of(scheme)

        ZStack {
            palette.bg.ignoresSafeArea()
            Group {
                if model.stage == .ready && model.normalizedVIN.count == 17 {
                    if host.isRealSession {
                        CarRootView(probeRunner: host.probeRunner)
                            .environmentObject(host.store)
                            .environmentObject(host.appearance)
                            .environmentObject(host.account)
                            .id(host.sessionGeneration)
                    } else {
                        CarSessionErrorView(
                            title: "无法读取车辆数据",
                            message: host.sessionError ?? "无法读取登录会话",
                            onRetry: { host.rebuildIfNeeded() },
                            onBack: { Task { await host.account.logout() } },
                            backTitle: "退出登录 / 重新登录"
                        )
                    }
                } else {
                    AccountPageView(presence: model, showsCloseButton: false)
                        .environmentObject(host.store)
                        .environmentObject(host.appearance)
                        .environmentObject(host.account)
                        .environment(\.carPalette, palette)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(palette.bg.ignoresSafeArea())
                }
            }
        }
        .environment(\.carPalette, palette)
        .preferredColorScheme(scheme)
        .tint(palette.accent)
        .task {
            model.triggerAutoPrepareKey()
            model.bootPassiveRuntime()
        }
        .onAppear {
            host.appearance.refreshSystemScheme()
        }
        .onOpenURL { url in
            _ = shortcuts.open(url.absoluteString)
        }
        .onChange(of: shortcuts.pending, initial: true) { _, newValue in
            if newValue != nil {
                showLegacyForShortcut = true
            }
        }
        .onChange(of: phase) { _, value in
            legacySession.phase(value)
            model.recordPhase(value)
        }
        .fullScreenCover(isPresented: $showLegacyForShortcut) {
            GarageRoot(onClose: {
                showLegacyForShortcut = false
                shortcuts.pending = nil
            })
            .carPageSurface()
            .environment(\.carPalette, .dark)
            .preferredColorScheme(.dark)
        }
    }
}
