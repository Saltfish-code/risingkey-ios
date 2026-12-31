import SwiftUI

enum CarTab: Hashable {
    case control
    case vehicle
    case me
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

    var id: String { rawValue }
}

/// 新版原生界面根视图（原型 v6 结构：车控 / 车辆 / 我的）。
/// 目前通过 `CarRootView.preview()` 或从旧界面入口以全屏方式打开，不替换 `KeyPresenceApp` 的正式根。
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
    @StateObject private var probeRunner = ProbeRunner()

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
                            openAccount: { tab = .me }
                        )
                    case .vehicle:
                        VehiclePageView(segment: $vehicleSegment,
                                        openSheet: { sheet = $0 },
                                        openClimate: {
                                            smartTab = .climate
                                            smartSceneId = nil
                                            showSmartPage = true
                                        })
                    case .me:
                        AccountPageView(openSheet: { sheet = $0 })
                            .environmentObject(probeRunner)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                CarTabBar(tab: $tab)
            }

            VStack(spacing: 8) {
                CarReceiptOverlay()
                Spacer()
                if let toast = store.toast {
                    CarToastView(text: toast)
                        .padding(.bottom, 86)
                        .onTapGesture { store.toast = nil }
                }
            }
            .animation(.easeOut(duration: 0.2), value: store.toast)
            .animation(.easeOut(duration: 0.2), value: store.activeReceipt)
        }
        .environment(\.carPalette, palette)
        .preferredColorScheme(scheme)
        .sheet(item: $sheet) { item in
            sheetContent(item)
                .environment(\.carPalette, palette)
                .presentationDetents([.medium, .large])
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
            if store.service.isMock {
                await store.refreshAll()
            }
        }
    }

    @ViewBuilder
    private func sheetContent(_ item: CarSheet) -> some View {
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
            item(.me, "我的", "person")
        }
        .padding(.vertical, 8)
        .background(p.bg)
    }

    private func item(_ target: CarTab, _ title: String, _ icon: String) -> some View {
        Button {
            tab = target
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 44, height: 28)
                Text(title).font(.system(size: 11, weight: .semibold))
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
