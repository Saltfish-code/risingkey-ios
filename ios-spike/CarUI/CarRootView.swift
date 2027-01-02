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
    @Environment(\.scenePhase) private var scenePhase

    @State private var tab: CarTab = .control
    @State private var sheet: CarSheet?
    @State private var showSmartPage = false
    @State private var smartTab: SmartPageTab = .climate
    @State private var smartSceneId: Int64?
    @State private var vehicleSegment: VehicleSegment = .status
    /// 页面内有自绘遮罩弹窗时，暂时隐藏复核横幅、回执浮层与 Dock，避免压在遮罩上面。
    @State private var modalActive = false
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
            CarAmbientBackground(palette: palette)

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
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 84)
            }

            if !modalActive {
                VStack {
                    Spacer()
                    CarDock(tab: $tab)
                        .padding(.bottom, 18)
                }
                .ignoresSafeArea(.container, edges: .bottom)
                .ignoresSafeArea(.keyboard)
            }
        }
        .overlay(alignment: .bottom) {
            CarToastLayer(bottomPadding: 86, dedupeReceipt: true)
                .animation(.easeOut(duration: 0.2), value: store.toast)
        }
        .onPreferenceChange(CarModalActiveKey.self) { active in
            modalActive = active
        }
        .sensoryFeedback(.success, trigger: store.activeReceipt) { _, receipt in
            appearance.hapticsEnabled && receipt?.status == .confirmed
        }
        .sensoryFeedback(.error, trigger: store.activeReceipt) { _, receipt in
            appearance.hapticsEnabled && (receipt?.status == .failed || receipt?.status == .timeout)
        }
        // 复核横幅与回执浮层放进顶部安全区插入视图：出现时把内容向下推，不再盖住页面。
        .safeAreaInset(edge: .top, spacing: 6) {
            if !modalActive {
                VStack(spacing: 8) {
                    CarReviewBanner()
                    CarReceiptOverlay()
                }
                .animation(.easeOut(duration: 0.2), value: store.activeReceipt)
            }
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
                .carSheetSurface()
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
                .carPageSurface()
                .environmentObject(store)
                .environmentObject(appearance)
                .environmentObject(account)
                .environment(\.carPalette, palette)
                .preferredColorScheme(scheme)
        }
        .task {
            await store.refreshAll()
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await store.runActiveSnapshotRefresh()
        }
        .onAppear {
            appearance.refreshSystemScheme()
        }
    }

}

/// 原型顶部 ambient 光晕（styles.css: --ambient-1/--ambient-2）。
private struct CarAmbientBackground: View {
    let palette: CarPalette

    var body: some View {
        ZStack {
            palette.bg.ignoresSafeArea()
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                RadialGradient(colors: [palette.ambient1, Color.clear],
                               center: UnitPoint(x: 0.5, y: 0.0),
                               startRadius: 0,
                               endRadius: max(w * 0.78, 280))
                    .frame(width: w * 1.2, height: h * 0.56)
                    .position(x: w * 0.5, y: h * 0.02)
                RadialGradient(colors: [palette.ambient2, Color.clear],
                               center: .center,
                               startRadius: 0,
                               endRadius: max(w * 0.55, 220))
                    .frame(width: w * 0.95, height: h * 0.46)
                    .position(x: w * 0.84, y: h * 0.24)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

/// 统一的二级弹层内容；根视图与账号弹层各自用本地 sheet 承载，避免弹层上再叠弹层时互相抢占。
struct CarSheetContent: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p
    let item: CarSheet

    var body: some View {
        ZStack {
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
        }
        .overlay(alignment: .bottom) {
            CarToastLayer(bottomPadding: 18)
                .animation(.easeOut(duration: 0.2), value: store.toast)
        }
        // 弹层内只用 Toast + 按钮/内联状态反馈；不再叠加根级回执卡，避免回执卡占顶部、遮住弹层标题或与 Toast 重复。
        .safeAreaInset(edge: .top, spacing: 6) {
            if store.needsReview && store.activeReceipt == nil {
                CarReviewBanner()
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if store.service.isMock {
                CarPreviewStrip(isMock: true)
            }
        }
    }
}

/// 原型悬浮 Dock：190×58 胶囊，底部 18pt，90×48 选中滑块，横向图标+文字。
private struct CarDock: View {
    @Binding var tab: CarTab
    @Environment(\.carPalette) private var p

    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(p.dockActive)
                .frame(width: 90, height: 48)
                .offset(x: tab == .vehicle ? 90 : 0)
                .animation(.spring(response: 0.4, dampingFraction: 0.82), value: tab)

            HStack(spacing: 0) {
                item(.control, "车控", "icon_car_side")
                item(.vehicle, "车辆", "icon_gauge")
            }
        }
        .padding(5)
        .frame(width: 190, height: 58)
        .background(
            Capsule()
                .fill(p.glass)
                .shadow(color: Color.black.opacity(p.isDark ? 0.48 : 0.16),
                        radius: p.isDark ? 17 : 14, x: 0, y: p.isDark ? 14 : 12)
        )
        .accessibilityElement(children: .contain)
    }

    private func item(_ target: CarTab, _ title: String, _ icon: String) -> some View {
        Button {
            tab = target
        } label: {
            HStack(spacing: 6) {
                if icon == "icon_car_side" {
                    CarIconBox("icon_car_side", width: 26, height: 19)
                } else {
                    CarIcon(icon, size: 21)
                }
                Text(title)
                    .font(.car(12, weight: .semibold))
            }
            .foregroundStyle(tab == target ? p.dockActiveText : p.dockText)
            .frame(width: 90, height: 48)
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
