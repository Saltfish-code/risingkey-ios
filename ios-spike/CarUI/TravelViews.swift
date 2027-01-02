import SwiftUI
import Foundation

struct TimeEditorTarget: Identifiable {
    let id = UUID()
    let index: Int?
    let period: TravelScenePeriod
}

/// 首页场景卡片与智慧出行列表共用的预约/立即执行逻辑；薄包装到 CarSceneCoordinator。
@MainActor
enum CarSceneActions {
    @discardableResult
    static func runNow(_ scene: TravelScene, store: CarStore) async -> CarSceneActionResult {
        await CarSceneCoordinator(store: store).runNow(scene)
    }

    @discardableResult
    static func setEnabled(_ scene: TravelScene, enabled: Bool, store: CarStore) async -> CarSceneActionResult {
        await CarSceneCoordinator(store: store).setEnabled(scene, enabled: enabled)
    }

    /// 统一预约时间写入入口（时段开关、编辑、新增、删除），启用时同样走互斥检查。
    @discardableResult
    static func updatePeriods(_ scene: TravelScene, periods: [TravelScenePeriod], store: CarStore) async -> CarSceneActionResult {
        await CarSceneCoordinator(store: store).updatePeriods(scene, periods: periods)
    }
}

/// 智慧出行：场景列表 + 场景详情（预约开关、包含功能、预约时间、立即执行）。
struct TravelRootView: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p
    @Binding var selectedSceneId: Int64?

    @State private var editorTarget: TimeEditorTarget?
    @State private var closeConfirmScene: TravelScene?
    @State private var dontAskClose = false
    @State private var showExecLog = false
    @State private var lastActionResult: CarSceneActionResult?

    private var selectedScene: TravelScene? {
        guard let selectedSceneId else { return nil }
        return store.scenes.first { $0.sceneId == selectedSceneId }
    }

    var body: some View {
        ZStack {
            if let scene = selectedScene {
                detail(scene)
            } else {
                list
            }
            if let scene = closeConfirmScene {
                closeConfirmOverlay(scene)
            }
        }
        .carModalActive(closeConfirmScene != nil)
        .sheet(item: $editorTarget, onDismiss: { editorTarget = nil }) { target in
            TimeEditorSheet(target: target) { period, delete in
                await saveTime(period: period, delete: delete, sceneId: selectedSceneId)
            }
            .carSheetSurface()
            .environmentObject(store)
            .environment(\.carPalette, p)
            .preferredColorScheme(p.isDark ? .dark : .light)
            .presentationDetents([.large])
            .presentationBackground(p.sheet)
        }
        .sheet(isPresented: $showExecLog) {
            ExecLogSheet()
                .carSheetSurface()
                .environmentObject(store)
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.medium, .large])
                .presentationBackground(p.sheet)
        }
    }

    @ViewBuilder
    private var sceneActionResultCard: some View {
        if let result = lastActionResult {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 8) {
                        if !result.completed.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("已完成")
                                    .font(.car(12, weight: .bold))
                                    .foregroundStyle(p.mint)
                                Text(result.completed.joined(separator: "、"))
                                    .font(.car(12, weight: .medium))
                                    .foregroundStyle(p.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if !result.failed.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("未完成")
                                    .font(.car(12, weight: .bold))
                                    .foregroundStyle(p.red)
                                Text(result.failed.joined(separator: "、"))
                                    .font(.car(12, weight: .medium))
                                    .foregroundStyle(p.red)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if let msg = result.reloadMessage {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("列表刷新失败")
                                    .font(.car(12, weight: .bold))
                                    .foregroundStyle(p.amber)
                                Text("\(msg)，请重新加载")
                                    .font(.car(12, weight: .medium))
                                    .foregroundStyle(p.amber)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                    Button("关闭") {
                        lastActionResult = nil
                    }
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text2)
                    .buttonStyle(.plain)
                }
                if result.reloadMessage != nil {
                    Button {
                        Task { @MainActor in
                            if await store.retrySceneReload() {
                                lastActionResult = nil
                            }
                        }
                    } label: {
                        Text("重新加载")
                            .font(.car(13, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(CarSecondaryButtonStyle())
                }
            }
            .carCard(padding: 12, radius: 18)
        }
    }

    @ViewBuilder
    private var sceneReloadNoticeCard: some View {
        if let notice = store.sceneReloadNotice {
            VStack(alignment: .leading, spacing: 10) {
                Text("预约已保存，但场景列表刷新失败：\(notice)")
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.amber)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    Task { @MainActor in
                        if await store.retrySceneReload() {
                            lastActionResult = nil
                        }
                    }
                } label: {
                    Text("重新加载")
                        .font(.car(13, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(CarSecondaryButtonStyle())
            }
            .carCard(padding: 12, radius: 18)
        }
    }

    // MARK: - 列表

    private var list: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("预约出行")
                        .font(.car(23, weight: .bold))
                        .foregroundStyle(p.text)
                    Text("预约出发时间，车辆会提前开启空调和座椅，上车就是舒服的温度。")
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 4)
                .padding(.top, 2)

                sceneActionResultCard
                sceneReloadNoticeCard

                if store.isSceneActionBusy {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("正在提交场景操作，请稍候…")
                            .font(.car(12, weight: .medium))
                            .foregroundStyle(p.text2)
                    }
                    .padding(.horizontal, 4)
                }
                if store.scenes.isEmpty {
                    VStack(spacing: 10) {
                        CarIcon("icon_calendar", size: 28)
                            .foregroundStyle(p.text3)
                        Text("暂无出行场景")
                            .font(.car(15, weight: .semibold))
                            .foregroundStyle(p.text)
                        Text("登录并同步后会从官方接口读取夏日出行 / 冬日出行。")
                            .font(.car(12))
                            .foregroundStyle(p.text3)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, minHeight: 180)
                    .carCard(padding: 18, radius: 22)
                } else {
                    ForEach(sortedScenes) { scene in
                        sceneCard(scene)
                    }
                }

                Button {
                    showExecLog = true
                } label: {
                    HStack(spacing: 6) {
                        CarIcon("icon_clock", size: 14)
                        Text("执行记录")
                            .font(.car(12, weight: .semibold))
                    }
                    .foregroundStyle(p.text2)
                    .padding(.horizontal, 16)
                    .frame(height: 36)
                    .background(Capsule().fill(p.surface2))
                }
                .buttonStyle(PressableButtonStyle())
                .frame(maxWidth: .infinity)
                .padding(.top, 6)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
    }

    private var sortedScenes: [TravelScene] {
        let order = ["summer": 0, "winter": 1]
        return store.scenes.sorted { a, b in
            let ka = order[a.sceneCode ?? ""] ?? (a.name.contains("夏") ? 0 : (a.name.contains("冬") ? 1 : 2))
            let kb = order[b.sceneCode ?? ""] ?? (b.name.contains("夏") ? 0 : (b.name.contains("冬") ? 1 : 2))
            if ka != kb { return ka < kb }
            return a.sceneId < b.sceneId
        }
    }

    private func tint(for scene: TravelScene) -> Color {
        if scene.sceneCode == "winter" || scene.name.contains("冬") { return p.warm }
        if scene.sceneCode == "summer" || scene.name.contains("夏") { return p.cool }
        return p.accent
    }

    private func icon(for scene: TravelScene) -> String {
        if scene.sceneCode == "winter" || scene.name.contains("冬") { return "icon_snow" }
        if scene.sceneCode == "summer" || scene.name.contains("夏") { return "icon_sun" }
        return "icon_calendar"
    }

    private func sceneCard(_ scene: TravelScene) -> some View {
        let color = tint(for: scene)
        let on = scene.isAppointmentOn || scene.isRunning
        let appointmentOn = scene.isAppointmentOn
        return ZStack(alignment: .topTrailing) {
            Button {
                selectedSceneId = scene.sceneId
                Task { _ = await store.loadSceneDetail(scene) }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(p.isDark ? Color.black.opacity(0.26) : Color.white.opacity(0.68))
                        CarIcon(icon(for: scene), size: 22)
                            .foregroundStyle(color)
                    }
                    .frame(width: 46, height: 46)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(scene.name)
                            .font(.car(16, weight: .bold))
                            .foregroundStyle(p.text)
                        Text(scene.isRunning ? "备车中..." : scene.summaryText)
                            .font(.car(11, weight: .medium))
                            .foregroundStyle(scene.isRunning ? color : p.text2)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 44)
                }
                .padding(.leading, 16)
                .padding(.trailing, 14)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(cardGradient(for: scene, on: on))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(color.opacity(on ? 0.18 : 0.10), lineWidth: 1)
                        )
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())

            Button {
                toggleScenePower(scene)
            } label: {
                Group {
                    if store.syncingSceneId == scene.sceneId || store.sceneActionSceneId == scene.sceneId {
                        ProgressView()
                            .controlSize(.small)
                            .tint(appointmentOn ? (p.isDark ? Color(hex: 0x052018) : .white) : p.text2)
                    } else {
                        CarIcon("icon_power", size: 16)
                            .foregroundStyle(appointmentOn ? (p.isDark ? Color(hex: 0x052018) : .white) : p.text2)
                    }
                }
                .frame(width: 38, height: 38)
                .background(Circle().fill(appointmentOn ? p.mint : (p.isDark ? Color.black.opacity(0.30) : Color.white.opacity(0.78))))
                .shadow(color: appointmentOn ? p.mint.opacity(0.28) : .clear, radius: 8, y: 4)
            }
            .buttonStyle(.plain)
            .disabled(store.isSceneActionBusy || store.syncingSceneId != nil)
            .opacity((store.isSceneActionBusy || store.syncingSceneId != nil) ? 0.6 : 1)
            .padding(.top, 14)
            .padding(.trailing, 14)
            .accessibilityLabel(appointmentOn ? "关闭\(scene.name)预约" : "开启\(scene.name)预约")
        }
    }

    private func cardGradient(for scene: TravelScene, on: Bool) -> LinearGradient {
        let summer = scene.sceneCode == "summer" || scene.name.contains("夏")
        if summer {
            let colors: [Color] = p.isDark
                ? [Color(hex: 0x13263D), Color(hex: 0x101A2A), Color(hex: 0x2A1A2E)]
                : [Color(hex: 0xE3F1FF), Color(hex: 0xF4F7FF), Color(hex: 0xFFEFF3)]
            return LinearGradient(colors: colors.map { $0.opacity(on ? 1 : 0.82) }, startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            let colors: [Color] = p.isDark
                ? [Color(hex: 0x35231A), Color(hex: 0x1C1920), Color(hex: 0x2C1A26)]
                : [Color(hex: 0xFFF1E3), Color(hex: 0xFFF8F1), Color(hex: 0xFFE7DA)]
            return LinearGradient(colors: colors.map { $0.opacity(on ? 1 : 0.82) }, startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private func sceneSubtitle(_ scene: TravelScene) -> String {
        if scene.isRunning { return "正在备车，点卡片查看详情或关闭" }
        if let first = scene.firstEnabledTimeText, scene.enabledPeriodCount > 0 {
            return "已预约 \(scene.enabledPeriodCount) 个行程 · 最近 \(first)"
        }
        return "暂无预约行程"
    }

    private func toggleScenePower(_ scene: TravelScene) {
        let on = scene.isAppointmentOn
        if on {
            if dontAskClose {
                Task { await setSceneEnabled(scene, enabled: false) }
            } else {
                closeConfirmScene = scene
            }
        } else {
            Task { await setSceneEnabled(scene, enabled: true) }
        }
    }

    private func publishSceneResult(_ result: CarSceneActionResult) {
        if result.succeeded && result.reloadMessage == nil {
            lastActionResult = nil
            store.showToast(result.summary)
        } else {
            // 失败/需重试统一用页面结果卡承载（含重试按钮），不再同时弹同文 Toast。
            lastActionResult = result
        }
    }

    private func setSceneEnabled(_ scene: TravelScene, enabled: Bool) async {
        let result = await CarSceneActions.setEnabled(scene, enabled: enabled, store: store)
        publishSceneResult(result)
    }

    private func closeConfirmOverlay(_ scene: TravelScene) -> some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { closeConfirmScene = nil }
            VStack(spacing: 14) {
                Text("确定\(scene.name)关闭？")
                    .font(.car(18, weight: .bold)).foregroundStyle(p.text)
                Text("关闭后，该场景所有已预约时间将停用；随时可以重新开启。")
                    .font(.car(13)).foregroundStyle(p.text2).multilineTextAlignment(.center)
                Button {
                    dontAskClose.toggle()
                } label: {
                    HStack(spacing: 8) {
                        CarCheckSquare(selected: dontAskClose)
                        Text("不再提醒（本次使用期间）").font(.car(13, weight: .medium)).foregroundStyle(p.text2)
                        Spacer()
                    }
                    .frame(minHeight: 36)
                }
                .buttonStyle(.plain)
                HStack(spacing: 10) {
                    Button("取消") { closeConfirmScene = nil }
                        .buttonStyle(CarSecondaryButtonStyle())
                    Button("关闭预约") {
                        let target = scene
                        closeConfirmScene = nil
                        Task { await setSceneEnabled(target, enabled: false) }
                    }
                    .buttonStyle(CarPrimaryButtonStyle())
                }
            }
            .padding(22)
            .frame(maxWidth: 320)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(p.sheet))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.line2, lineWidth: 1))
            .padding(.horizontal, 36)
        }
    }

    // MARK: - 详情

    private func detail(_ scene: TravelScene) -> some View {
        let color = tint(for: scene)
        let loading = store.syncingSceneId == scene.sceneId && !scene.detailLoaded
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                sceneActionResultCard
                sceneReloadNoticeCard

                if store.isSceneActionBusy {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("正在提交场景操作，请稍候…")
                            .font(.car(12, weight: .medium))
                            .foregroundStyle(p.text2)
                    }
                    .padding(.horizontal, 4)
                }
                Button {
                    selectedSceneId = nil
                } label: {
                    HStack(spacing: 2) {
                        CarIcon("icon_chevron", size: 12)
                            .rotationEffect(.degrees(180))
                        Text("全部出行")
                            .font(.car(13, weight: .semibold))
                    }
                    .foregroundStyle(p.text2)
                    .frame(minHeight: 32)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if loading {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("正在从官方接口读取场景详情…").font(.car(13)).foregroundStyle(p.text2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 160)
                } else {
                    detailHeader(scene, color: color)
                    if scene.detailLoaded {
                        functionsCard(scene, color: color)
                        periodsCard(scene, color: color)
                        executeButton(scene, color: color)

                        Button {
                            showExecLog = true
                        } label: {
                            HStack(spacing: 6) {
                                CarIcon("icon_clock", size: 13)
                                Text("执行记录")
                                    .font(.car(12, weight: .semibold))
                            }
                            .foregroundStyle(p.text2)
                            .padding(.horizontal, 16)
                            .frame(height: 36)
                            .background(Capsule().fill(p.surface2))
                        }
                        .buttonStyle(PressableButtonStyle())
                        .frame(maxWidth: .infinity)
                        .padding(.top, 2)
                    } else {
                        Button("重新读取场景详情") {
                            Task { _ = await store.loadSceneDetail(scene) }
                        }
                        .buttonStyle(CarSecondaryButtonStyle())
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .overlay(alignment: .bottom) {
            if let job = store.activeSceneJob, job.sceneId == scene.sceneId {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small).tint(p.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(job.name) · 备车中").font(.car(13, weight: .bold)).foregroundStyle(p.text)
                        Text("已下发，等待车辆执行。进度以官方回执为准。")
                            .font(.car(11)).foregroundStyle(p.text2)
                    }
                    Spacer()
                    Button("知道了") { store.finishSceneJob() }
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.accent)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(p.sheet))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(p.line2, lineWidth: 1))
                .padding(.horizontal, 18)
                .padding(.bottom, 10)
            }
        }
    }

    private func detailHeader(_ scene: TravelScene, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle().fill(color.opacity(p.isDark ? 0.22 : 0.14))
                    CarIcon(icon(for: scene), size: 22)
                        .foregroundStyle(color)
                }
                .frame(width: 50, height: 50)

                VStack(alignment: .leading, spacing: 3) {
                    Text(scene.name)
                        .font(.car(20, weight: .bold))
                        .foregroundStyle(p.text)
                    Text(scene.isRunning ? "正在备车" : scene.summaryText)
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(scene.isRunning ? color : p.text2)
                }
                Spacer(minLength: 8)

                Button {
                    toggleScenePower(scene)
                } label: {
                    Group {
                        if store.syncingSceneId == scene.sceneId || store.sceneActionSceneId == scene.sceneId {
                            ProgressView()
                                .controlSize(.small)
                                .tint(scene.isAppointmentOn ? (p.isDark ? Color(hex: 0x052018) : .white) : p.text2)
                        } else {
                            CarIcon("icon_power", size: 16)
                                .foregroundStyle(scene.isAppointmentOn ? (p.isDark ? Color(hex: 0x052018) : .white) : p.text2)
                        }
                    }
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(scene.isAppointmentOn ? p.mint : p.surface2))
                }
                .buttonStyle(.plain)
                .disabled(store.isSceneActionBusy || store.syncingSceneId != nil)
                .opacity((store.isSceneActionBusy || store.syncingSceneId != nil) ? 0.6 : 1)
                .accessibilityLabel(scene.isAppointmentOn ? "关闭预约开关" : "开启预约开关")
            }

            Text(scene.sceneCode == "winter" || scene.name.contains("冬")
                 ? "出发前预热座舱，打开空调与座椅加热，让上车就是舒服的温度。"
                 : "出发前给座舱降温通风，打开空调与座椅通风，上车即享清凉。")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(cardGradient(for: scene, on: scene.isAppointmentOn || scene.isRunning))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(color.opacity(0.12), lineWidth: 1))
        )
    }

    private func functionsCard(_ scene: TravelScene, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("包含功能")
                .font(.car(11, weight: .semibold))
                .foregroundStyle(p.text2)
                .padding(.horizontal, 4)
                .padding(.bottom, 8)

            VStack(spacing: 0) {
                if scene.functions.isEmpty {
                    Text("官方场景没有返回可识别的功能。")
                        .font(.car(12))
                        .foregroundStyle(p.text3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 14)
                } else {
                    ForEach(Array(scene.functions.enumerated()), id: \.element.id) { index, fn in
                        Button {
                            toggleFunction(scene: scene, function: fn)
                        } label: {
                            HStack(spacing: 10) {
                                CarSelectCircle(selected: fn.enabled)
                                Text(fn.name)
                                    .font(.car(14, weight: .medium))
                                    .foregroundStyle(p.text)
                                Spacer(minLength: 8)
                                if let param = fn.params.first(where: { $0.paramValue != nil }) {
                                    Text(paramText(param, functionName: fn.name))
                                        .font(.car(11, weight: .medium))
                                        .foregroundStyle(p.text3)
                                        .lineLimit(1)
                                }
                            }
                            .frame(minHeight: 46)
                            .padding(.horizontal, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(fn.name)，\(fn.enabled ? "已启用" : "未启用")")

                        if index != scene.functions.count - 1 {
                            Divider().overlay(p.hairline).padding(.leading, 42)
                        }
                    }
                    .disabled(store.isSceneActionBusy)
                }
            }
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(p.surface))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(p.hairline, lineWidth: 1))
        }
    }

    /// 把官方返回的 JSON/枚举码/无单位数字转成可读文案；未知原始值宁可隐藏，不在主界面外露。
    private func paramText(_ param: TravelSceneParam, functionName: String) -> String {
        guard let raw = param.paramValue?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return "" }
        if raw.hasPrefix("[") || raw.hasPrefix("{") {
            if let data = raw.data(using: .utf8),
               let object = try? JSONSerialization.jsonObject(with: data) {
                var names: [String] = []
                func collect(_ any: Any) {
                    if let array = any as? [Any] {
                        array.forEach(collect)
                    } else if let dict = any as? [String: Any] {
                        if let key = dict["key"] as? String, !key.isEmpty { names.append(key) }
                        else if let name = dict["name"] as? String, !name.isEmpty { names.append(name) }
                    }
                }
                collect(object)
                var seen = Set<String>()
                let unique = names.filter { seen.insert($0).inserted }
                if !unique.isEmpty { return unique.joined(separator: "、") }
            }
            return ""
        }
        let codeMap: [String: String] = [
            "WL01": "低强度", "WL02": "中强度", "WL03": "高强度",
            "HL01": "低档", "HL02": "中档", "HL03": "高档",
            "VL01": "低强度", "VL02": "中强度", "VL03": "高强度"
        ]
        if let mapped = codeMap[raw.uppercased()] { return mapped }
        if let unit = param.unit?.trimmingCharacters(in: .whitespacesAndNewlines), !unit.isEmpty {
            return "\(raw) \(unit)"
        }
        if Double(raw) != nil {
            let isTemperature = functionName.contains("空调") || functionName.contains("温度") || (param.name ?? "").contains("温度")
            if isTemperature, let value = Double(raw), value >= 0, value <= 40 { return "\(raw)℃" }
            return ""
        }
        // 长串字母数字混合码（非展示文案）不直接露出。
        if raw.count > 10, raw.rangeOfCharacter(from: .decimalDigits) != nil,
           raw.rangeOfCharacter(from: .uppercaseLetters) != nil {
            return ""
        }
        return raw
    }

    private func toggleFunction(scene: TravelScene, function: TravelSceneFunction) {
        guard !store.isSceneActionBusy else { return }
        let latest = store.scenes.first(where: { $0.sceneId == scene.sceneId }) ?? scene
        guard latest.detailLoaded, let raw = latest.rawDetail else {
            store.showToast("场景详情未载入，无法保存")
            return
        }
        let key = function.functionCode ?? function.functionId.map(String.init) ?? function.name
        guard let updated = TravelSceneEditor.setFunctionEnabled(raw, functionId: key, enabled: !function.enabled) else {
            store.showToast("官方详情里没有找到该功能项")
            return
        }
        Task { _ = await store.updateScene(updated) }
    }

    private func periodsCard(_ scene: TravelScene, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("预约出行")
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.text2)
                Spacer()
                Text("\(scene.periods.count)/\(TravelSceneEditor.maxPeriods)")
                    .font(.car(10, weight: .semibold))
                    .foregroundStyle(p.text3)
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 8)

            VStack(spacing: 0) {
                if scene.periods.isEmpty {
                    Text("还没有预约时间")
                        .font(.car(12))
                        .foregroundStyle(p.text3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 14)
                } else {
                    ForEach(Array(scene.periods.enumerated()), id: \.offset) { index, period in
                        HStack(spacing: 8) {
                            Button {
                                togglePeriod(scene: scene, index: index)
                            } label: {
                                CarSelectCircle(selected: period.enabled)
                                    .frame(width: 32, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(store.isSceneActionBusy)
                            .accessibilityLabel(period.enabled ? "停用该时间" : "启用该时间")

                            Button {
                                editorTarget = TimeEditorTarget(index: index, period: period)
                            } label: {
                                HStack(spacing: 10) {
                                    Text(period.timeText)
                                        .font(.carNumber(15, weight: .bold))
                                        .foregroundStyle(period.enabled ? p.text : p.text3)
                                    Text(period.repeatText)
                                        .font(.car(10.5, weight: .semibold))
                                        .foregroundStyle(period.enabled ? p.text2 : p.text3)
                                        .lineLimit(1)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(period.enabled ? p.surface2 : p.surface3))
                                    Spacer(minLength: 4)
                                    CarIcon("icon_chevron", size: 11)
                                        .foregroundStyle(p.text3)
                                }
                                .frame(minHeight: 46)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(store.isSceneActionBusy)
                        }
                        .padding(.horizontal, 10)

                        if index != scene.periods.count - 1 {
                            Divider().overlay(p.hairline).padding(.leading, 50)
                        }
                    }
                }

                Button {
                    editorTarget = TimeEditorTarget(index: nil, period: defaultNewPeriod())
                } label: {
                    HStack(spacing: 6) {
                        CarIcon("icon_plus", size: 14)
                        Text(scene.periods.count >= TravelSceneEditor.maxPeriods ? "最多 3 个预约时间" : "添加预约时间")
                            .font(.car(13, weight: .semibold))
                    }
                    .foregroundStyle(scene.periods.count >= TravelSceneEditor.maxPeriods ? p.text3 : p.accent)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(scene.periods.count >= TravelSceneEditor.maxPeriods || store.isSceneActionBusy)
                .overlay(alignment: .top) {
                    if !scene.periods.isEmpty {
                        Divider().overlay(p.hairline)
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(p.surface))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(p.hairline, lineWidth: 1))
        }
    }

    private func defaultNewPeriod() -> TravelScenePeriod {
        TravelScenePeriod(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1, 2, 3, 4, 5])
    }

    private func executeButton(_ scene: TravelScene, color: Color) -> some View {
        Button {
            Task {
                switch scene.runState {
                case .running:
                    let outcome = await store.closeScene(scene)
                    switch outcome {
                    case .stopped:
                        lastActionResult = nil
                    case .running:
                        publishSceneResult(CarSceneActionResult(failed: ["关闭\(scene.name)后仍在运行，请稍后核实"]))
                    case .unknown(let reason, let needsReload):
                        publishSceneResult(CarSceneActionResult(failed: ["关闭\(scene.name)后状态未知，待核实"],
                                                                reloadMessage: needsReload ? reason : nil))
                    case .failed(let message):
                        publishSceneResult(CarSceneActionResult(failed: ["关闭\(scene.name)失败：\(message)"]))
                    }
                case .stopped:
                    let result = await CarSceneActions.runNow(scene, store: store)
                    publishSceneResult(result)
                case .unknown:
                    // 状态未知只提示并重新读取场景列表，不自动执行；成功后按钮按新状态重绘。
                    let ok = await store.retrySceneReload()
                    if !ok {
                        publishSceneResult(CarSceneActionResult(failed: ["\(scene.name)状态未知，请刷新后重试"],
                                                                reloadMessage: store.lastError ?? "场景列表读取失败"))
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                if store.sceneActionSceneId == scene.sceneId || store.syncingSceneId == scene.sceneId {
                    ProgressView().controlSize(.small).tint(scene.runState == .running ? color : (scene.runState == .stopped ? p.accentInk : p.text2))
                } else {
                    CarIcon(scene.runState == .running ? "icon_power" : (scene.runState == .stopped ? "icon_bolt" : "icon_info"), size: 14)
                }
                Text(scene.runState == .running ? "关闭执行" : (scene.runState == .stopped ? "立即执行一次" : "状态未知 · 刷新查看")).font(.car(15, weight: .semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(scene.runState == .running ? color : (scene.runState == .stopped ? p.accentInk : p.text))
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(scene.runState == .running ? color.opacity(0.16) : (scene.runState == .stopped ? p.accent : p.surface2)))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isSceneActionBusy || store.syncingSceneId != nil)
    }

    // MARK: - 编辑预约

    private func togglePeriod(scene: TravelScene, index: Int) {
        guard !store.isSceneActionBusy else { return }
        let latest = store.scenes.first(where: { $0.sceneId == scene.sceneId }) ?? scene
        guard latest.detailLoaded, latest.rawDetail != nil, latest.periods.indices.contains(index) else { return }
        var periods = latest.periods
        periods[index].appointmentSwitch = periods[index].enabled ? 0 : 1
        Task {
            let result = await CarSceneActions.updatePeriods(latest, periods: periods, store: store)
            publishSceneResult(result)
        }
    }

    private func saveTime(period: TravelScenePeriod, delete: Bool, sceneId: Int64?) async -> String? {
        guard let scene = store.scenes.first(where: { $0.sceneId == sceneId }) else {
            return "场景详情未载入，请返回列表重新进入。"
        }
        var periods = scene.periods
        if delete {
            guard let index = editorTarget?.index, periods.indices.contains(index) else {
                return "找不到要删除的预约时间，请返回重试。"
            }
            periods.remove(at: index)
        } else if let index = editorTarget?.index, periods.indices.contains(index) {
            periods[index] = period
        } else {
            guard periods.count < TravelSceneEditor.maxPeriods else {
                return "最多设置 3 个预约时间，请先删除一个再添加。"
            }
            periods.append(period)
        }
        // 互斥前置校验：目标场景仍有启用时段，而另一个场景正在开启/执行时，直接告诉用户先关闭哪个场景。
        if periods.contains(where: { $0.enabled }),
           let other = store.scenes.first(where: { $0.sceneId != scene.sceneId && ($0.isAppointmentOn || $0.isRunning) }) {
            return "「\(other.name)」正在开启，请先关闭它，再保存「\(scene.name)」预约。"
        }
        let result = await CarSceneActions.updatePeriods(scene, periods: periods, store: store)
        if result.succeeded {
            if let reload = result.reloadMessage, !reload.isEmpty {
                lastActionResult = result
            } else {
                lastActionResult = nil
                store.showToast(result.summary)
            }
            return nil
        }
        let reason = result.failed.joined(separator: "；")
        if !reason.isEmpty { return reason }
        return result.reloadMessage ?? "保存失败，请稍后重试。"
    }
}

// MARK: - 时间编辑弹层

struct TimeEditorSheet: View {
    let target: TimeEditorTarget
    let onSave: (TravelScenePeriod, Bool) async -> String?
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    @State private var hour: Int
    @State private var minute: Int
    @State private var days: Set<Int>
    @State private var enabled: Bool
    @State private var saving = false
    @State private var saveError: String?
    @State private var showDiscardConfirm = false

    private let hours = Array(0...23)
    private let minutes = Array(0...59)
    private let weekdayNames = ["一", "二", "三", "四", "五", "六", "日"]

    init(target: TimeEditorTarget, onSave: @escaping (TravelScenePeriod, Bool) async -> String?) {
        self.target = target
        self.onSave = onSave
        _hour = State(initialValue: min(23, max(0, target.period.hour)))
        _minute = State(initialValue: min(59, max(0, target.period.minutes)))
        _days = State(initialValue: Set(target.period.days.filter { (1...7).contains($0) }))
        _enabled = State(initialValue: target.period.enabled)
    }

    private var isEditing: Bool { target.index != nil }
    private var timeText: String { String(format: "%02d:%02d", hour, minute) }
    private var hasChanges: Bool {
        let originalDays = Set(target.period.days.filter { (1...7).contains($0) })
        return hour != min(23, max(0, target.period.hour))
            || minute != min(59, max(0, target.period.minutes))
            || days != originalDays
            || enabled != target.period.enabled
    }

    private func requestClose() {
        guard !saving else { return }
        if hasChanges { showDiscardConfirm = true } else { dismiss() }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if store.service.isMock {
                    CarPreviewStrip(isMock: true)
                }
                CarSheetHeader(title: isEditing ? "编辑预约时间" : "添加预约时间", subtitle: "到点由官方云端执行场景") { requestClose() }

                VStack(spacing: 4) {
                    Text("预约完成时间")
                        .font(.car(10, weight: .medium))
                        .foregroundStyle(p.text2)
                    Text(timeText)
                        .font(.carNumber(38, weight: .bold))
                        .foregroundStyle(p.text)
                        .monospacedDigit()
                }
                .padding(.top, 2)

                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.surface2)
                        .frame(height: 40)
                        .padding(.horizontal, 10)

                    HStack(spacing: 6) {
                        Picker("小时", selection: $hour) {
                            ForEach(hours, id: \.self) { value in
                                Text(String(format: "%02d", value))
                                    .font(.carNumber(23, weight: .semibold))
                                    .tag(value)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity)
                        .clipped()

                        Text(":")
                            .font(.carNumber(24, weight: .bold))
                            .foregroundStyle(p.text)
                            .offset(y: -2)

                        Picker("分钟", selection: $minute) {
                            ForEach(minutes, id: \.self) { value in
                                Text(String(format: "%02d", value))
                                    .font(.carNumber(23, weight: .semibold))
                                    .tag(value)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity)
                        .clipped()
                    }
                    .padding(.horizontal, 10)
                }
                .frame(height: 160)
                .padding(.horizontal, 14)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(p.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(p.hairline, lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("重复")
                            .font(.car(13, weight: .bold))
                            .foregroundStyle(p.text)
                        Spacer()
                        Text(days.isEmpty ? "仅一次" : repeatPreview)
                            .font(.car(11, weight: .semibold))
                            .foregroundStyle(p.text2)
                    }

                    HStack(spacing: 8) {
                        quickDay("工作日", days: [1, 2, 3, 4, 5])
                        quickDay("周末", days: [6, 7])
                        quickDay("每天", days: [1, 2, 3, 4, 5, 6, 7])
                    }

                    HStack(spacing: 6) {
                        ForEach(1...7, id: \.self) { day in
                            let selected = days.contains(day)
                            Button {
                                if selected { days.remove(day) } else { days.insert(day) }
                            } label: {
                                Text(weekdayNames[day - 1])
                                    .font(.car(12, weight: .bold))
                                    .foregroundStyle(selected ? p.accentInk : p.text2)
                                    .frame(maxWidth: .infinity, minHeight: 36)
                                    .background(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .fill(selected ? p.accent : p.surface2)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("周" + weekdayNames[day - 1])
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(p.surface))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))

                Toggle(isOn: $enabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("启用这个时间")
                            .font(.car(14, weight: .semibold))
                            .foregroundStyle(p.text)
                        Text("关闭后保留时间但不参与预约。")
                            .font(.car(11))
                            .foregroundStyle(p.text3)
                    }
                }
                .tint(p.mint)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(p.surface))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))

                if let saveError {
                    Text(saveError)
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    let period = TravelScenePeriod(appointmentSwitch: enabled ? 1 : 0, hour: hour,
                                                   minutes: minute, days: days.sorted())
                    Task { @MainActor in
                        saving = true
                        saveError = nil
                        let error = await onSave(period, false)
                        saving = false
                        if let error {
                            saveError = error
                        } else {
                            dismiss()
                        }
                    }
                } label: {
                    Group {
                        if saving {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small).tint(p.accentInk)
                                Text("保存中…")
                            }
                        } else {
                            Text("保存")
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(CarPrimaryButtonStyle())
                .disabled(saving)

                if isEditing {
                    Button(role: .destructive) {
                        let period = TravelScenePeriod(appointmentSwitch: enabled ? 1 : 0, hour: hour,
                                                       minutes: minute, days: days.sorted())
                        Task { @MainActor in
                            saving = true
                            saveError = nil
                            let error = await onSave(period, true)
                            saving = false
                            if let error {
                                saveError = error
                            } else {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if saving {
                                ProgressView().controlSize(.small).tint(p.red)
                            }
                            Text(saving ? "处理中…" : "删除这个时间")
                                .font(.car(14, weight: .semibold))
                                .foregroundStyle(p.red)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .disabled(saving)
                }
            }
            .padding(18)
            .disabled(saving)
        }
        .interactiveDismissDisabled(saving || hasChanges)
        .overlay {
            if showDiscardConfirm {
                CarConfirmDialog(
                    title: "放弃修改？",
                    message: "当前预约时间草稿尚未保存，返回后将丢失本次修改。",
                    actions: [
                        CarDialogAction(title: "继续编辑", role: .cancel) {
                            showDiscardConfirm = false
                        },
                        CarDialogAction(title: "放弃修改", role: .destructive) {
                            showDiscardConfirm = false
                            dismiss()
                        }
                    ],
                    onDismiss: { showDiscardConfirm = false }
                )
            }
        }
    }

    private var repeatPreview: String {
        let unique = days.sorted()
        if unique == Array(1...7) { return "每天" }
        if unique == [1, 2, 3, 4, 5] { return "工作日" }
        if unique == [6, 7] { return "周末" }
        return unique.map { "周" + weekdayNames[$0 - 1] }.joined(separator: "、")
    }

    private func quickDay(_ title: String, days target: Set<Int>) -> some View {
        let selected = days == target
        return Button {
            days = target
        } label: {
            Text(title)
                .font(.car(12, weight: .semibold))
                .foregroundStyle(selected ? p.accent : p.text2)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(selected ? p.accentSoft : p.surface2))
        }
        .buttonStyle(.plain)
    }
}
