import SwiftUI

enum CarTab: Hashable {
    case control
    case vehicle
}

enum SmartPageTab: String, Hashable {
    case climate
    case travel
}

enum VehicleSegment: String, Hashable {
    case status
    case trips
}

enum CarSheet: String, Identifiable, Hashable {
    case windows
    case tiresDoors
    case parking
    case key
    case operationLog
    case execLog
    case probe
    case account
    case charging

    var id: String { rawValue }
}

/// 新版原生界面根视图（原型 v6/v7 结构：底部固定「车控 / 车辆」两个入口，账号与设置从右上角头像进入）。
/// 新版车控主界面：由 CarAppRoot 作为正式根接管；预览仍可通过 CarPreviewHost / CarRealHost 打开。
@MainActor
struct CarRootView: View {
    @EnvironmentObject private var store: CarStore
    @EnvironmentObject private var appearance: AppearanceStore
    @EnvironmentObject private var account: AccountStore

    @State private var tab: CarTab = .control
    @State private var sheet: CarSheet?
    @State private var showSmartPage = false
    @State private var smartTab: SmartPageTab = .climate
    @State private var smartSceneId: Int64?
    @State private var vehicleSegment: VehicleSegment = .status
    @StateObject private var probeRunner: ProbeRunner
    private let onExit: (() -> Void)?

    init(probeRunner: ProbeRunner? = nil, onExit: (() -> Void)? = nil) {
        _probeRunner = StateObject(wrappedValue: probeRunner ?? ProbeRunner())
        self.onExit = onExit
    }

    var body: some View {
        let scheme = appearance.preferredScheme()
        let palette = CarPalette.of(scheme)
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                Group {
                    switch tab {
                    case .control:
                        ControlHomeView(
                            openSmartPage: { target, sceneId in
                                smartTab = target
                                smartSceneId = sceneId
                                showSmartPage = true
                            },
                            openSheet: { sheet = $0 },
                            openAccount: { sheet = .account },
                            openVehicle: {
                                vehicleSegment = .status
                                tab = .vehicle
                            }
                        )
                    case .vehicle:
                        VehiclePageView(segment: $vehicleSegment,
                                        openSheet: { sheet = $0 },
                                        openClimate: {
                                            smartTab = .climate
                                            smartSceneId = nil
                                            showSmartPage = true
                                        })
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                CarTabBar(tab: $tab)
            }

            VStack(spacing: 8) {
                CarReviewBanner()
                CarReceiptOverlay()
            }
            .animation(.easeOut(duration: 0.2), value: store.activeReceipt)
        }
        .overlay(alignment: .bottom) {
            CarToastLayer(bottomPadding: 86)
                .animation(.easeOut(duration: 0.2), value: store.toast)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if onExit != nil || store.service.isMock {
                CarPreviewStrip(onExit: onExit, isMock: store.service.isMock)
            }
        }
        .environment(\.carPalette, palette)
        .preferredColorScheme(scheme)
        .environmentObject(probeRunner)
        .sheet(item: $sheet) { item in
            CarSheetContent(item: item)
                .environmentObject(store)
                .environmentObject(appearance)
                .environmentObject(account)
                .environment(\.carPalette, palette)
                .preferredColorScheme(scheme)
                .presentationDetents(item == .account ? [.large] : [.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.sheet)
        }
        .fullScreenCover(isPresented: $showSmartPage) {
            SmartClimateRootView(initialTab: smartTab, initialSceneId: smartSceneId)
                .environmentObject(store)
                .environmentObject(appearance)
                .environmentObject(account)
                .environment(\.carPalette, palette)
                .preferredColorScheme(scheme)
        }
        .task {
            await store.refreshAll()
        }
        .onAppear {
            appearance.refreshSystemScheme()
        }
    }

}

/// 统一的二级弹层内容；根视图与账号弹层各自用本地 sheet 承载，避免弹层上再叠弹层时互相抢占。
struct CarSheetContent: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p
    let item: CarSheet

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                switch item {
                case .windows:
                    WindowsSheet()
                case .tiresDoors:
                    TiresDoorsSheet()
                case .parking:
                    ParkingSheet()
                case .key:
                    DigitalKeySheet()
                case .operationLog:
                    OperationLogSheet()
                case .execLog:
                    ExecLogSheet()
                case .probe:
                    ProbeSheet(snapshotProvider: { CarSnapshotMapper.summaryLine(store.snapshot) })
                case .account:
                    AccountPageView(presence: store.service.isMock ? nil : PresenceModel.shared)
                case .charging:
                    ChargingSheet()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 8) {
                CarReviewBanner()
                CarReceiptOverlay()
            }
            .animation(.easeOut(duration: 0.2), value: store.activeReceipt)
        }
        .overlay(alignment: .bottom) {
            CarToastLayer(bottomPadding: 18)
                .animation(.easeOut(duration: 0.2), value: store.toast)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if store.service.isMock {
                CarPreviewStrip(isMock: true)
            }
        }
    }
}

private struct CarTabBar: View {
    @Binding var tab: CarTab
    @Environment(\.carPalette) private var p

    var body: some View {
        HStack(spacing: 0) {
            item(.control, "车控", "car.side")
            item(.vehicle, "车辆", "gauge.medium")
        }
        .padding(.top, 6)
        .padding(.bottom, 4)
        .background(
            p.bg.overlay(alignment: .top) {
                Rectangle().fill(p.hairline).frame(height: 1)
            }
        )
    }

    private func item(_ target: CarTab, _ title: String, _ icon: String) -> some View {
        Button {
            tab = target
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 44, height: 26)
                Text(title).font(.car(11, weight: .semibold))
            }
            .foregroundStyle(tab == target ? p.accent : p.dockText)
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(tab == target ? .isSelected : [])
    }
}

extension CarRootView {
    /// 只用本地替身数据的预览装配，不发网络或蓝牙。
    @MainActor
    static func previewStore(preset: MockPreset = .locked) -> (CarStore, AppearanceStore, AccountStore) {
        let service = MockCarService(preset: preset)
        let bridge = PreviewVehicleKeyBridge(state: VehicleKeyState(
            bleState: .authenticated, connected: true, passiveArmed: true, passiveActive: true,
            sensitivity: .normal, lastAuthAt: Date(), keyStatus: .active,
            validUntil: "长期有效", keyIdMasked: "••••9926", healthLabel: "正常"))
        let store = CarStore(service: service, keyBridge: bridge, resolver: nil, clientId: "preview")
        return (store, AppearanceStore(), AccountStore(service: MockAccountService()))
    }
}
