import SwiftUI
import MapKit
import CoreLocation
import PhotosUI
import UIKit

// MARK: - 车窗

struct WindowsSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p
    @State private var selection: CarWindowAction = .vent

    private var windows: CarSnapshot.Windows? { store.snapshot.security?.windows }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "车窗", subtitle: "选择后一次性下发到四个车窗") { dismiss() }

                HStack(spacing: 8) {
                    ForEach(CarWindow.allCases, id: \.self) { window in
                        windowCell(window)
                    }
                }

                VStack(spacing: 8) {
                    optionRow(.close, icon: "icon_window_close", detail: "四个车窗全部关闭")
                    optionRow(.vent, icon: "icon_window_vent", detail: "四窗留出一条缝通风")
                    optionRow(.open, icon: "icon_window_open", detail: "四个车窗全部打开")
                }

                Button {
                    store.send(.windows(action: selection, targets: Set(CarWindow.allCases)))
                    dismiss()
                } label: {
                    Text("确定 · \(selection.label)").frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(CarPrimaryButtonStyle())

                Text("车窗动作会移动玻璃，请确认车内和车旁无人、无夹挡物。")
                    .font(.car(11)).foregroundStyle(p.text3)
            }
            .padding(18)
        }
    }

    private func windowCell(_ window: CarWindow) -> some View {
        let value = windows?[window]
        let text: String
        switch value {
        case .some(0): text = "已关"
        case .some(1): text = "通风"
        case .some(2): text = "全开"
        default: text = "未知"
        }
        return VStack(spacing: 4) {
            Text(window.label.replacingOccurrences(of: "窗", with: ""))
                .font(.car(11, weight: .semibold)).foregroundStyle(p.text3)
            Text(text).font(.car(13, weight: .bold)).foregroundStyle(value == 0 ? p.text2 : p.accent)
        }
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
    }

    private func optionRow(_ action: CarWindowAction, icon: String, detail: String) -> some View {
        let selected = selection == action
        return Button {
            selection = action
        } label: {
            HStack(spacing: 12) {
                CarIcon(icon, size: 18)
                    .foregroundStyle(selected ? p.accent : p.text2)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(selected ? p.accentSoft : p.surface2))
                VStack(alignment: .leading, spacing: 2) {
                    Text(action.label).font(.car(14, weight: .semibold)).foregroundStyle(p.text)
                    Text(detail).font(.car(11)).foregroundStyle(p.text3)
                }
                Spacer()
                CarSelectCircle(selected: selected)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? p.accentSoft.opacity(0.6) : p.surface2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 胎压与门窗

struct TiresDoorsSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    private var snapshot: CarSnapshot { store.snapshot }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "胎压与门窗", subtitle: tireSubtitle) { dismiss() }

                topView

                HStack(spacing: 0) {
                    statusItem(icon: "icon_lock", text: lockText, warn: false)
                    Rectangle().fill(p.hairline).frame(width: 1, height: 18)
                    statusItem(icon: "icon_window", text: windowText, warn: snapshot.security?.anyWindowOpen == true)
                    Rectangle().fill(p.hairline).frame(width: 1, height: 18)
                    statusItem(icon: "icon_trunk", text: trunkText, warn: snapshot.security?.trunkOpen == true)
                }
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous).fill(p.surface)
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))
                )
            }
            .padding(18)
        }
    }

    private var tireSubtitle: String {
        guard let tires = snapshot.tires else { return "胎压未知" }
        let values = [tires.fl?.bar, tires.fr?.bar, tires.rl?.bar, tires.rr?.bar].compactMap { $0 }
        if values.isEmpty { return "胎压未知" }
        if values.contains(where: { $0 < 2.0 || $0 > 2.9 }) { return "胎压异常，请检查" }
        return "四轮正常"
    }

    private var topView: some View {
        ZStack {
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [p.isDark ? Color.white.opacity(0.08) : p.accent.opacity(0.10), Color.clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 230)

            Image(p.isDark ? "R7TopDark" : "R7TopLight")
                .resizable()
                .scaledToFit()
                .frame(height: 232)
                .shadow(color: p.isDark ? .black.opacity(0.35) : .black.opacity(0.12), radius: 14, y: 10)

            GeometryReader { geo in
                let cx = geo.size.width / 2
                let cy = geo.size.height / 2
                tireCorner(.frontLeft, alignRight: true)
                    .frame(width: 72, alignment: .trailing)
                    .position(x: cx - 106, y: cy - 62)
                tireCorner(.frontRight, alignRight: false)
                    .frame(width: 72, alignment: .leading)
                    .position(x: cx + 106, y: cy - 62)
                tireCorner(.rearLeft, alignRight: true)
                    .frame(width: 72, alignment: .trailing)
                    .position(x: cx - 106, y: cy + 70)
                tireCorner(.rearRight, alignRight: false)
                    .frame(width: 72, alignment: .leading)
                    .position(x: cx + 106, y: cy + 70)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 250)
        .accessibilityElement(children: .contain)
    }

    private func tireCorner(_ corner: CarCorner, alignRight: Bool) -> some View {
        let pressure = snapshot.tires?[corner]?.bar
        let abnormal = pressure.map { $0 < 2.0 || $0 > 2.9 } ?? false
        let color = abnormal ? p.amber : p.text
        return VStack(alignment: alignRight ? .trailing : .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(pressure.map { String(format: "%.1f", $0) } ?? "--")
                    .font(.carNumber(19, weight: .bold))
                    .foregroundStyle(color)
                Text("bar")
                    .font(.car(9.5, weight: .semibold))
                    .foregroundStyle(abnormal ? p.amber : p.text2)
            }
            Text(corner.label)
                .font(.car(10, weight: .medium))
                .foregroundStyle(p.text2)
        }
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(corner.label)胎压 \(pressure.map { String(format: "%.1f bar", $0) } ?? "未知")")
    }

    private func statusItem(icon: String, text: String, warn: Bool) -> some View {
        HStack(spacing: 5) {
            CarIcon(icon, size: 15)
                .foregroundStyle(warn ? p.amber : p.text2)
            Text(text)
                .font(.car(11.5, weight: .semibold))
                .foregroundStyle(warn ? p.amber : p.text2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private var lockText: String {
        switch snapshot.security?.locked {
        case .some(true): return "已锁车"
        case .some(false): return "已解锁"
        case .none: return "车锁未知"
        }
    }

    private var trunkText: String {
        switch snapshot.security?.trunkOpen {
        case .some(true): return "后备箱已开"
        case .some(false): return "后备箱已关"
        case .none: return "后备箱未知"
        }
    }

    private var windowText: String {
        let values = snapshot.security?.windows
        let list = [values?.fl, values?.fr, values?.rl, values?.rr]
        if list.allSatisfy({ $0 == 0 }) { return "车窗已关" }
        if list.allSatisfy({ $0 == nil }) { return "车窗未知" }
        let open = list.compactMap { $0 }.filter { $0 > 0 }.count
        return "\(open) 个车窗未关"
    }
}

// MARK: - 停放位置

struct ParkingSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    @State private var camera: MapCameraPosition = .automatic
    @State private var refreshing = false
    @State private var refreshTask: Task<Void, Never>?
    @State private var resolvedPlaceName: String?
    @State private var geocodeTask: Task<Void, Never>?
    @AppStorage("car.location.calibration") private var locationCalibration = "none"
    @StateObject private var parkingMemory = ParkingMemoryStore()
    @State private var noteDraft = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var photoPreview: UIImage?
    @State private var photoBusy = false

    private var location: CarSnapshot.Location? { store.snapshot.location }

    private var realCoordinate: CLLocationCoordinate2D? {
        guard let loc = location,
              CarCoordinate.isValid(latitude: loc.lat, longitude: loc.lng),
              let lat = loc.lat, let lng = loc.lng else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }

    /// 地图展示/导航坐标：按用户选择的校准模式从云端原值换算（演示点不转换）。
    private var mapCoordinate: CLLocationCoordinate2D? {
        guard let raw = realCoordinate else { return nil }
        switch locationCalibration {
        case "wgs84ToGcj02":
            let c = CarCoordinateTransform.wgs84ToGcj02(latitude: raw.latitude, longitude: raw.longitude)
            return CLLocationCoordinate2D(latitude: c.lat, longitude: c.lng)
        case "gcj02ToWgs84":
            let c = CarCoordinateTransform.gcj02ToWgs84(latitude: raw.latitude, longitude: raw.longitude)
            return CLLocationCoordinate2D(latitude: c.lat, longitude: c.lng)
        default:
            return raw
        }
    }

    private var coordinate: CLLocationCoordinate2D? {
        mapCoordinate ?? (store.service.isMock ? CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737) : nil)
    }

    private var isDemoCoordinate: Bool { realCoordinate == nil && coordinate != nil }

    private var coordinateKey: String {
        guard let c = coordinate else { return "none|\(locationCalibration)" }
        return String(format: "%.5f,%.5f|%@", c.latitude, c.longitude, locationCalibration)
    }

    private var spotCoordinate: CLLocationCoordinate2D? { realCoordinate }

    private var spotKey: String {
        guard let c = spotCoordinate else { return "none" }
        return String(format: "%.5f,%.5f", c.latitude, c.longitude)
    }

    private var currentMemory: ParkingMemory? {
        guard let c = spotCoordinate else { return nil }
        return parkingMemory.memory(lat: c.latitude, lng: c.longitude)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CarSheetHeader(title: "车辆位置", subtitle: "实时位置与导航") { dismiss() }

                mapCard

                if isDemoCoordinate {
                    Text("当前是本地预览的演示位置；真实车辆需先由接口层上报经纬度。")
                        .font(.car(11, weight: .medium))
                        .foregroundStyle(p.amber)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.amberSoft))
                }

                VStack(spacing: 0) {
                    infoRow("位置", resolvedPlaceName ?? location?.displayPlaceLine ?? (isDemoCoordinate ? "演示位置" : "未知"))
                    Divider().overlay(p.hairline)
                    infoRow("停放地", location?.parkedLabel ?? location?.subtitle ?? "未知")
                    Divider().overlay(p.hairline)
                    infoRow("坐标", coordinateText)
                    Divider().overlay(p.hairline)
                    infoRow("停放时长", parkedSinceText)
                    Divider().overlay(p.hairline)
                    infoRow("位置更新", isDemoCoordinate ? "演示位置" : (location?.updatedAt.map(timeText) ?? "未知"))
                    Divider().overlay(p.hairline)
                    infoRow("请求时间", store.snapshot.vehicle.requestedAt.map(timeText) ?? "未知")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(p.surface)
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))
                )

                VStack(alignment: .leading, spacing: 10) {
                    Text("车位记录")
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.text)

                    TextField("楼层 / 区域 / 车位号", text: $noteDraft)
                        .font(.car(13, weight: .medium))
                        .foregroundStyle(p.text)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.surface2))
                        .disabled(spotCoordinate == nil)
                        .onChange(of: noteDraft) { _, value in
                            guard let c = spotCoordinate else { return }
                            parkingMemory.setNote(value, lat: c.latitude, lng: c.longitude)
                        }

                    if let preview = photoPreview {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 150)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        HStack(spacing: 10) {
                            PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                                Text("更换照片")
                                    .font(.car(12, weight: .semibold))
                                    .foregroundStyle(p.accent)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.plain)

                            Button("删除照片") {
                                guard let c = spotCoordinate else { return }
                                parkingMemory.removePhoto(lat: c.latitude, lng: c.longitude)
                                photoPreview = nil
                                photoItem = nil
                            }
                            .font(.car(12, weight: .semibold))
                            .foregroundStyle(p.text2)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .buttonStyle(.plain)
                        }
                    } else if photoBusy {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small).tint(p.text2)
                            Text("处理照片中…")
                                .font(.car(12, weight: .medium))
                                .foregroundStyle(p.text3)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    } else {
                        PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                            HStack(spacing: 6) {
                                CarIcon("icon_pin", size: 14)
                                Text("添加车位照片")
                            }
                            .font(.car(13, weight: .semibold))
                            .foregroundStyle(p.text)
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .disabled(spotCoordinate == nil)
                    }

                    Text("备注和照片仅保存在本机，不上传、不写入导出或报告。")
                        .font(.car(11))
                        .foregroundStyle(p.text3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(p.surface)
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))
                )
                .onChange(of: photoItem) { _, item in
                    handlePhotoSelection(item)
                }

                HStack(spacing: 10) {
                    Button {
                        refreshLocation()
                    } label: {
                        HStack(spacing: 6) {
                            if refreshing {
                                ProgressView().controlSize(.small).tint(p.text)
                            } else {
                                CarIcon("icon_refresh", size: 14)
                            }
                            Text(refreshing ? "刷新中…" : "刷新位置")
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(CarSecondaryButtonStyle())
                    .disabled(refreshing)

                    Button {
                        openNavigation(walking: false)
                    } label: {
                        HStack(spacing: 6) {
                            CarIcon("icon_arrow_right", size: 14)
                            Text("驾车导航")
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(CarSecondaryButtonStyle())
                    .disabled(coordinate == nil)

                    Button {
                        openNavigation(walking: true)
                    } label: {
                        HStack(spacing: 6) {
                            CarIcon("icon_route", size: 14)
                            Text("步行导航")
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(CarSecondaryButtonStyle())
                    .disabled(coordinate == nil)
                }

                Button {
                    store.send(.seek(start: true, seconds: 30))
                    dismiss()
                } label: {
                    HStack(spacing: 8) {
                        CarIcon("icon_horn_seek", size: 15)
                        Text("闪灯鸣笛寻车")
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(CarPrimaryButtonStyle())

                Text("点「驾车导航」或「步行导航」会打开 Apple 地图并规划到车辆位置的路线；地图与坐标以车辆上报为准，不编造位置。")
                    .font(.car(11)).foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 2)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text("位置校准")
                            .font(.car(12, weight: .semibold))
                            .foregroundStyle(p.text)
                        Spacer()
                        Picker("位置校准", selection: $locationCalibration) {
                            Text("不校正（云端原值）").tag("none")
                            Text("WGS-84 → GCJ-02").tag("wgs84ToGcj02")
                            Text("GCJ-02 → WGS-84").tag("gcj02ToWgs84")
                        }
                        .pickerStyle(.menu)
                        .tint(p.accent)
                        .font(.car(12, weight: .medium))
                    }

                    Text("地图标注和 Apple 地图导航偏移几百米时，可逐个尝试两种校正；车辆上报原值不变。")
                        .font(.car(11))
                        .foregroundStyle(p.text3)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("云端坐标格式码：\(location?.coordSysFmt.map(String.init) ?? "未知")")
                        .font(.car(11, weight: .medium))
                        .foregroundStyle(p.text2)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(p.surface)
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))
                )
            }
            .padding(18)
        }
        .onAppear {
            updateCamera()
            updateResolvedPlaceName()
            loadParkingMemory()
        }
        .task {
            guard !refreshing, !store.isLoadingSnapshot else { return }
            refreshLocation()
        }
        .onChange(of: coordinateKey) { _, _ in
            updateCamera()
            updateResolvedPlaceName()
        }
        .onChange(of: spotKey) { _, _ in
            loadParkingMemory()
        }
        .onDisappear {
            refreshTask?.cancel()
            refreshTask = nil
            refreshing = false
            geocodeTask?.cancel()
            geocodeTask = nil
        }
    }

    @ViewBuilder
    private var mapCard: some View {
        if let coord = coordinate {
            Map(position: $camera) {
                Annotation("车辆位置", coordinate: coord) {
                    ZStack {
                        Circle().fill(p.accent.opacity(0.18)).frame(width: 44, height: 44)
                        Circle().fill(p.accent).frame(width: 24, height: 24)
                        CarIcon("icon_car_side", size: 15)
                            .foregroundStyle(.white)
                    }
                    .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
                }
            }
            .mapStyle(.standard(elevation: .flat))
            .frame(height: 210)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.hairline, lineWidth: 1))
            .overlay(alignment: .bottomLeading) {
                if isDemoCoordinate {
                    Text("演示位置")
                        .font(.car(10, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.black.opacity(0.55)))
                        .padding(10)
                }
            }
        } else {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2)
                    CarIcon("icon_pin", size: 24)
                        .foregroundStyle(p.text3)
                }
                .frame(width: 44, height: 44)
                Text("车辆未上报实时坐标")
                    .font(.car(15, weight: .bold)).foregroundStyle(p.text)
                Text("可点下方「刷新位置」重试；有坐标后这里会显示地图。")
                    .font(.car(12, weight: .medium)).foregroundStyle(p.text3)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 200)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(p.surface)
                    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.hairline, lineWidth: 1))
            )
        }
    }

    /// 仅真实车辆坐标时逆地理显示地址名；演示坐标不请求，失败时静默保留 nil。
    private func updateResolvedPlaceName() {
        geocodeTask?.cancel()
        geocodeTask = nil
        guard let coord = realCoordinate else {
            resolvedPlaceName = nil
            return
        }
        let location = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        geocodeTask = Task { @MainActor in
            do {
                let placemarks = try await CLGeocoder().reverseGeocodeLocation(location)
                guard !Task.isCancelled else { return }
                guard let placemark = placemarks.first else { return }
                let name = placemark.name?.trimmingCharacters(in: .whitespacesAndNewlines)
                if let name, !name.isEmpty {
                    resolvedPlaceName = name
                    return
                }
                let parts = [placemark.subLocality, placemark.thoroughfare, placemark.locality]
                    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                if !parts.isEmpty {
                    resolvedPlaceName = parts.joined()
                }
            } catch {
                // 逆地理失败或取消时保持“未知/演示位置”
            }
        }
    }

    private func updateCamera() {
        guard let coord = coordinate else { return }
        camera = .region(MKCoordinateRegion(center: coord,
                                            span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)))
    }

    private func refreshLocation() {
        guard !refreshing else { return }
        refreshing = true
        refreshTask?.cancel()
        refreshTask = Task { @MainActor in
            await store.refreshSnapshot(showSpinner: true)
            refreshing = false
            guard !Task.isCancelled else { return }
            updateCamera()
            if let err = store.lastError, coordinate != nil {
                store.showToast(err)
            } else if coordinate == nil {
                store.showToast("车辆仍未上报实时坐标")
            }
        }
    }

    private func loadParkingMemory() {
        noteDraft = currentMemory?.note ?? ""
        photoPreview = currentMemory.flatMap { parkingMemory.photoImage(for: $0) }
        photoBusy = false
        photoItem = nil
    }

    private func handlePhotoSelection(_ item: PhotosPickerItem?) {
        guard let item, let c = spotCoordinate else { return }
        photoBusy = true
        Task { @MainActor in
            defer { photoBusy = false }
            guard let data = try? await item.loadTransferable(type: Data.self), !Task.isCancelled else { return }
            let ok = parkingMemory.savePhoto(data: data, lat: c.latitude, lng: c.longitude)
            if ok {
                photoPreview = currentMemory.flatMap { parkingMemory.photoImage(for: $0) }
            } else {
                store.showToast("照片保存失败，请重试")
            }
            photoItem = nil
        }
    }

    private func openNavigation(walking: Bool = false) {
        if isDemoCoordinate {
            store.showToast("当前是演示位置，真实坐标上报后再导航")
            return
        }
        guard let raw = realCoordinate, CLLocationCoordinate2DIsValid(raw),
              let coord = coordinate, CLLocationCoordinate2DIsValid(coord) else {
            store.showToast("车辆位置坐标无效，暂时无法导航")
            return
        }
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coord))
        item.name = location?.title ?? "车辆位置"
        let mode = walking ? MKLaunchOptionsDirectionsModeWalking : MKLaunchOptionsDirectionsModeDriving
        _ = item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: mode])
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d HH:mm"
        return formatter.string(from: date)
    }

    private var coordinateText: String {
        guard let c = realCoordinate ?? (store.service.isMock ? coordinate : nil) else { return "未知" }
        // 显示云端原值（演示点保持原样）
        return String(format: "%.4f, %.4f", c.latitude, c.longitude)
    }

    private var parkedSinceText: String {
        guard let since = location?.parkedSince else { return "未知" }
        let minutes = max(0, Int(Date().timeIntervalSince(since) / 60))
        if minutes < 60 { return "\(minutes) 分钟" }
        return "\(minutes / 60) 小时 \(minutes % 60) 分钟"
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.car(13, weight: .medium)).foregroundStyle(p.text3)
            Spacer()
            Text(value).font(.car(13, weight: .semibold)).foregroundStyle(p.text).lineLimit(1)
        }
        .frame(minHeight: 44)
    }
}

// MARK: - 数字钥匙

struct DigitalKeySheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    private var key: VehicleKeyState { store.keyState }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "数字钥匙", subtitle: statusSubtitle) { dismiss() }

                hero

                HStack {
                    Spacer()
                    CarPill(text: pillText, color: pillColor, background: pillBackground)
                    Spacer()
                }

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("无感解锁")
                                .font(.car(13.5, weight: .semibold))
                                .foregroundStyle(p.text)
                            Text("靠近车辆自动解锁，离开后由车端决定落锁")
                                .font(.car(11))
                                .foregroundStyle(p.text3)
                        }
                        Spacer()
                        Toggle("", isOn: passiveBinding).labelsHidden().tint(p.accent)
                    }
                    .padding(.horizontal, 2)
                    .padding(.vertical, 12)

                    Divider().overlay(p.hairline)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("感应距离")
                                .font(.car(12, weight: .semibold))
                                .foregroundStyle(p.text)
                            Spacer()
                            Text(key.sensitivity.label)
                                .font(.car(11, weight: .medium))
                                .foregroundStyle(p.text2)
                        }
                        HStack(spacing: 3) {
                            ForEach(KeySensitivity.allCases, id: \.self) { level in
                                sensitivityButton(level)
                            }
                        }
                        .padding(3)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
                        Text("5 档对应原厂标定资料；默认第 3 档「默认」。")
                            .font(.car(11)).foregroundStyle(p.text3)
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 2)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(p.surface)
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))
                )

                VStack(spacing: 10) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        infoCell(icon: "icon_phone", title: "设备", value: store.snapshot.key?.deviceName ?? "未命名")
                        infoCell(icon: "icon_bluetooth", title: "通道", value: key.connected ? "蓝牙已连接" : "未连接")
                        infoCell(icon: "icon_clock", title: "最近认证", value: timeText(key.lastAuthAt ?? store.snapshot.key?.lastAuthAt))
                        infoCell(icon: "icon_shield", title: "有效期", value: key.validUntil ?? store.snapshot.key?.validUntil ?? "未知")
                    }
                    Divider().overlay(p.hairline)
                    HStack(spacing: 8) {
                        CarIcon("icon_key", size: 13).foregroundStyle(p.text3).frame(width: 18)
                        Text("钥匙编号").font(.car(10, weight: .medium)).foregroundStyle(p.text3)
                        Spacer()
                        Text(key.keyIdMasked ?? store.snapshot.key?.keyIdMasked ?? "未知")
                            .font(.car(12, weight: .semibold)).foregroundStyle(p.text2)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(p.surface)
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1))
                )

                Text("无感解锁、RKE 与感应距离由现有无感引擎负责；此页目前通过 VehicleKeyBridge 适配器读取状态。未接入真实引擎时显示的是预览替身数据。")
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 2)
            }
            .padding(18)
        }
    }

    private var hero: some View {
        ZStack {
            Circle()
                .stroke(p.accent.opacity(key.passiveArmed ? 0.18 : 0.08), lineWidth: 1.5)
                .frame(width: 106, height: 106)
            Circle()
                .stroke(p.accent.opacity(key.passiveArmed ? 0.22 : 0.10), lineWidth: 1.5)
                .frame(width: 84, height: 84)
            Circle()
                .stroke(p.accent.opacity(key.passiveArmed ? 0.28 : 0.12), lineWidth: 1.5)
                .frame(width: 62, height: 62)
            Circle()
                .fill(
                    key.canSendRKE || key.passiveArmed
                    ? LinearGradient(colors: [p.accent.opacity(0.95), p.accent], startPoint: .topLeading, endPoint: .bottomTrailing)
                    : LinearGradient(colors: [p.surface2, p.surface3], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .frame(width: 54, height: 54)
                .shadow(color: (key.canSendRKE || key.passiveArmed) ? p.accent.opacity(0.28) : .clear, radius: 14, y: 8)
            CarKeyGlyph(size: 24)
                .foregroundStyle((key.canSendRKE || key.passiveArmed) ? p.accentInk : p.text2)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 116)
    }

    private var pillText: String {
        key.keyStatus == .active ? "钥匙有效" : keyStatusText
    }

    private var pillColor: Color {
        key.keyStatus == .active ? p.mint : p.amber
    }

    private var pillBackground: Color {
        key.keyStatus == .active ? p.mintSoft : p.amberSoft
    }

    private var passiveBinding: Binding<Bool> {
        Binding(get: { self.key.passiveArmed }, set: { value in
            Task { @MainActor in try? await self.store.keyBridge.setPassiveArmed(value) }
        })
    }

    private func sensitivityButton(_ level: KeySensitivity) -> some View {
        let selected = key.sensitivity == level
        return Button {
            Task { @MainActor in try? await store.keyBridge.setSensitivity(level) }
        } label: {
            Text(level.label)
                .font(.car(11, weight: .semibold))
                .foregroundStyle(selected ? p.accentInk : p.text2)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(selected ? p.accent : Color.clear))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("感应距离" + level.label)
    }

    private func infoCell(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 8) {
            CarIcon(icon, size: 14)
                .foregroundStyle(p.text3)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.car(10, weight: .medium))
                    .foregroundStyle(p.text3)
                Text(value)
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
    }

    private var statusSubtitle: String {
        key.passiveArmed ? "无感解锁已开启" : "无感解锁未开启"
    }

    private var bleTitle: String {
        switch key.bleState {
        case .authenticated: return "蓝牙钥匙已连接"
        case .connecting: return "正在连接车辆…"
        case .scanning: return "正在寻找车辆…"
        case .unsupported: return "蓝牙不可用"
        case .disconnected: return "蓝牙已断开"
        case .idle: return "蓝牙未连接"
        }
    }

    private var healthText: String {
        if let label = key.healthLabel, !label.isEmpty { return "常驻状态：\(label)" }
        return key.passiveActive ? "常驻无感监听中" : "尚未进入无感监听"
    }

    private var keyStatusText: String {
        switch key.keyStatus {
        case .active: return "有效"
        case .notActivated: return "未激活"
        case .expired: return "已过期"
        case .unknown: return "状态未知"
        }
    }

    private func timeText(_ date: Date?) -> String {
        guard let date else { return "未知" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - 操作记录 / 执行记录

struct OperationLogSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CarSheetHeader(title: "操作记录", subtitle: "最近 30 条，仅保存在本机") { dismiss() }
                if store.operationLog.isEmpty {
                    VStack(spacing: 8) {
                        CarIcon("icon_clock", size: 26).foregroundStyle(p.text3)
                        Text("还没有操作记录").font(.car(13, weight: .semibold)).foregroundStyle(p.text2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 140)
                } else {
                    VStack(spacing: 0) {
                        ForEach(store.operationLog) { item in
                            logRow(item)
                            if item.id != store.operationLog.last?.id { Divider().overlay(p.hairline) }
                        }
                    }
                    .carCard(padding: 4, radius: 20)
                }
            }
            .padding(18)
        }
    }

    private func logRow(_ item: CarCommandReceipt) -> some View {
        HStack(spacing: 10) {
            CarIcon(symbol(item.status), size: 16)
                .foregroundStyle(color(item.status))
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.label).font(.car(13, weight: .semibold)).foregroundStyle(p.text)
                Text("\(item.channel == .ble ? "蓝牙" : "云端") · \(statusText(item.status))")
                    .font(.car(11, weight: .medium)).foregroundStyle(p.text3)
            }
            Spacer()
            Text(timeText(item.completedAt ?? item.acceptedAt))
                .font(.car(11, weight: .medium)).foregroundStyle(p.text3)
        }
        .padding(.horizontal, 10)
        .frame(minHeight: 52)
    }

    private func symbol(_ status: CarCommandStatus) -> String {
        switch status {
        case .confirmed: return "icon_check"
        case .failed: return "icon_close"
        case .pending: return "icon_clock"
        case .timeout, .needsReview: return "icon_alert"
        }
    }

    private func color(_ status: CarCommandStatus) -> Color {
        switch status {
        case .confirmed: return p.mint
        case .failed: return p.red
        case .pending: return p.accent
        case .timeout, .needsReview: return p.amber
        }
    }

    private func statusText(_ status: CarCommandStatus) -> String {
        switch status {
        case .confirmed: return "已确认"
        case .failed: return "失败"
        case .pending: return "等待回执"
        case .timeout: return "超时"
        case .needsReview: return "未确认，待人工核实"
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: date)
    }
}

struct ExecLogSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                if store.service.isMock {
                    CarPreviewStrip(isMock: true)
                }
                CarSheetHeader(title: "执行记录", subtitle: "预约执行与手动执行") { dismiss() }
                VStack(spacing: 8) {
                    CarIcon("icon_clock", size: 28).foregroundStyle(p.text3)
                    Text("官方执行记录接口待接入").font(.car(14, weight: .semibold)).foregroundStyle(p.text)
                    Text("已定位到 execute/history/v2 等候选路径，参数尚未核对；确认前不显示编造记录。本机手动执行场景后会出现在操作记录里。")
                        .font(.car(12)).foregroundStyle(p.text2).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 160)
                .carCard(padding: 18, radius: 22)

                if !store.operationLog.isEmpty {
                    Text("本机最近操作").font(.car(13, weight: .bold)).foregroundStyle(p.text)
                    VStack(spacing: 0) {
                        ForEach(store.operationLog.prefix(6)) { item in
                            HStack {
                                Text(item.label).font(.car(13, weight: .semibold)).foregroundStyle(p.text)
                                Spacer()
                                Text(item.status == .confirmed ? "已确认" : "未确认")
                                    .font(.car(11, weight: .semibold))
                                    .foregroundStyle(item.status == .confirmed ? p.mint : p.amber)
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 40)
                            if item.id != store.operationLog.prefix(6).last?.id { Divider().overlay(p.hairline) }
                        }
                    }
                    .carCard(padding: 4, radius: 18)
                }
            }
            .padding(18)
        }
    }
}
