import SwiftUI

struct VehiclePageView: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.carPalette) private var p
    @Binding var segment: VehicleSegment
    let openSheet: (CarSheet) -> Void
    let openClimate: () -> Void
    @State private var selectedTrip: TripsPayload.Trip?
    @State private var syncing = false

    private var snapshot: CarSnapshot { store.snapshot }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 10)

            ScrollView(showsIndicators: false) {
                if segment == .status {
                    statusPage
                } else {
                    tripsPage
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .padding(.horizontal, 18)
        }
        .sheet(item: $selectedTrip) { trip in
            TripDetailSheet(trip: trip)
                .environment(\.carPalette, p)
                .preferredColorScheme(p.isDark ? .dark : .light)
                .presentationDetents([.medium, .large])
                .presentationBackground(p.sheet)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("车辆").font(.system(size: 23, weight: .heavy)).foregroundStyle(p.text)
            CarOnlineDot(online: snapshot.vehicle.online)
            Button {
                guard !syncing else { return }
                syncing = true
                Task {
                    await store.refreshAll()
                    syncing = false
                }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(p.text2)
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("同步车况")
            Spacer()
            CarSegmented(items: [("状态", VehicleSegment.status), ("行程", VehicleSegment.trips)], selection: $segment)
                .frame(width: 132)
        }
    }

    // MARK: - 状态页

    private var statusPage: some View {
        VStack(spacing: 12) {
            HStack {
                Label(cabinText, systemImage: "thermometer.medium")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(p.text2)
                Spacer()
                Text("上次更新 " + syncTimeText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(p.text3)
            }

            topViewCard

            batteryCard

            healthGrid

            detailRows
        }
        .padding(.bottom, 16)
    }

    private var cabinText: String {
        guard let c = snapshot.climate?.cabinC else { return "车内温度 --" }
        return String(format: "车内温度 %.0f°C", c)
    }

    private var syncTimeText: String {
        guard let date = snapshot.vehicle.lastSyncAt else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d HH:mm"
        return formatter.string(from: date)
    }

    private var topViewCard: some View {
        Button {
            openSheet(.tiresDoors)
        } label: {
            ZStack {
                VStack(spacing: 0) {
                    HStack {
                        tireLabel(.frontLeft)
                        Spacer()
                        tireLabel(.frontRight)
                    }
                    Spacer()
                    topCarSilhouette
                        .frame(width: 118, height: 176)
                    Spacer()
                    HStack {
                        tireLabel(.rearLeft)
                        Spacer()
                        tireLabel(.rearRight)
                    }
                }
                .padding(14)
            }
            .frame(height: 230)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(LinearGradient(colors: [p.surface, p.surface2], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(p.hairline, lineWidth: 1))
            )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("胎压与门窗")
    }

    private var topCarSilhouette: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 44, style: .continuous)
                .fill(p.isDark ? Color(hex: 0x1B2330) : Color(hex: 0xE3E8EF))
                .overlay(RoundedRectangle(cornerRadius: 44, style: .continuous).stroke(p.line2, lineWidth: 1))
            VStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(p.accent.opacity(0.25))
                    .frame(width: 74, height: 30)
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(p.isDark ? Color(hex: 0x2A3444) : Color(hex: 0xCFD8E4))
                    .frame(width: 84, height: 62)
                    .overlay(
                        Image(systemName: "bolt.car.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(p.text3)
                    )
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(p.accent.opacity(0.18))
                    .frame(width: 70, height: 22)
            }
            .padding(.vertical, 12)
        }
    }

    private func tireLabel(_ corner: CarCorner) -> some View {
        let reading = snapshot.tires?[corner]
        let pressure = reading?.bar
        let abnormal = pressure.map { $0 < 2.0 || $0 > 2.9 } ?? false
        return VStack(alignment: .leading, spacing: 2) {
            Text(corner.label).font(.system(size: 10, weight: .semibold)).foregroundStyle(p.text3)
            HStack(spacing: 2) {
                Text(pressure.map { String(format: "%.1f", $0) } ?? "--")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(abnormal ? p.amber : p.text)
                Text("bar").font(.system(size: 10, weight: .medium)).foregroundStyle(p.text3)
            }
            if let temp = reading?.tempC {
                Text(String(format: "%.0f°C", temp)).font(.system(size: 10, weight: .medium)).foregroundStyle(p.text3)
            }
        }
        .frame(width: 64, alignment: .leading)
    }

    private var batteryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(batteryStatusText)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(batteryStatusColor)
                Spacer()
                Text(rangeText).font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)
            }
            CarBatteryBar(soc: snapshot.battery?.soc, charging: snapshot.charging, height: 9)
            HStack {
                Text(socLineText).font(.system(size: 12, weight: .medium)).foregroundStyle(p.text2)
                Spacer()
                if let limit = snapshot.battery?.chargeLimitPct, snapshot.charging {
                    Text(String(format: "上限 %.0f%%", limit)).font(.system(size: 12, weight: .medium)).foregroundStyle(p.text2)
                }
            }
        }
        .carCard(padding: 14, radius: 20)
    }

    private var batteryStatusText: String {
        if snapshot.charging { return "充电中" }
        if snapshot.lowBattery { return "电量偏低" }
        return "电量正常"
    }

    private var batteryStatusColor: Color {
        if snapshot.charging { return p.mint }
        if snapshot.lowBattery { return p.red }
        return p.text
    }

    private var rangeText: String {
        guard let range = snapshot.battery?.rangeKm else { return "-- km" }
        return String(format: "%.0f km", range)
    }

    private var socLineText: String {
        let soc = snapshot.battery?.soc.map { String(format: "%.0f%%", $0) } ?? "--"
        if snapshot.charging {
            let limit = snapshot.battery?.chargeLimitPct.map { String(format: "%.0f%%", $0) } ?? "--"
            let remain = snapshot.battery?.remainMin.map { " · 约 \($0) 分钟" } ?? ""
            return "充电中 · 到 \(limit)\(remain)"
        }
        let soh = snapshot.battery?.sohPct.map { String(format: " · 健康 %.0f%%", $0) } ?? ""
        return "电量 \(soc)\(soh)"
    }

    private var healthGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            healthCell(icon: "road.lanes", title: "总行驶里程", value: odometerText, detail: "累计", warn: false)
            healthCell(icon: "battery.100percent", title: "动力电池", value: hvTitle, detail: hvDetail, warn: snapshot.lowBattery && !snapshot.charging)
            healthCell(icon: "bolt.batteryblock", title: "12V 蓄电池", value: voltageTitle, detail: "电压", warn: (snapshot.telemetry?.voltage12v ?? 99) < 12.0)
            healthCell(icon: "circle.dashed", title: "胎压监测", value: tireTitle, detail: tireDetail, warn: tireWarning)
        }
    }

    private var odometerText: String {
        guard let km = snapshot.telemetry?.odometerKm else { return "--" }
        return String(format: "%.0f km", km)
    }

    private var hvTitle: String {
        if snapshot.charging { return "充电中" }
        if snapshot.lowBattery { return "电量偏低" }
        return "正常"
    }

    private var hvDetail: String {
        if let soh = snapshot.battery?.sohPct { return String(format: "健康 %.0f%%", soh) }
        return "健康 --"
    }

    private var voltageTitle: String {
        guard let v = snapshot.telemetry?.voltage12v else { return "未知" }
        return String(format: "%.1f V", v)
    }

    private var tireWarning: Bool {
        guard let tires = snapshot.tires else { return false }
        let values = [tires.fl?.bar, tires.fr?.bar, tires.rl?.bar, tires.rr?.bar].compactMap { $0 }
        return values.contains { $0 < 2.0 || $0 > 2.9 }
    }

    private var lowTireCorner: CarCorner? {
        guard let tires = snapshot.tires else { return nil }
        return CarCorner.allCases.first { corner in
            guard let bar = tires[corner]?.bar else { return false }
            return bar < 2.0
        }
    }

    private var tireTitle: String {
        guard let corner = lowTireCorner, let bar = snapshot.tires?[corner]?.bar else {
            return snapshot.tires == nil ? "未知" : "正常"
        }
        return "\(corner.label)偏低"
    }

    private var tireDetail: String {
        if let corner = lowTireCorner, let bar = snapshot.tires?[corner]?.bar {
            return String(format: "%.1f bar", bar)
        }
        return "四轮压力"
    }

    private func healthCell(icon: String, title: String, value: String, detail: String, warn: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 12, weight: .semibold)).foregroundStyle(warn ? p.amber : p.text3)
                Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(p.text2)
            }
            Text(value).font(.system(size: 17, weight: .bold)).foregroundStyle(warn ? p.amber : p.text).lineLimit(1).minimumScaleFactor(0.75)
            Text(detail).font(.system(size: 11, weight: .medium)).foregroundStyle(p.text3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .carCard(padding: 12, radius: 18)
    }

    private var detailRows: some View {
        VStack(spacing: 0) {
            detailRow(icon: "door.left.hand.open", title: "门窗与后备箱", value: doorsSummary) { openSheet(.tiresDoors) }
            Divider().overlay(p.hairline)
            detailRow(icon: "fanblades", title: "空调", value: acSummary) { openClimate() }
            Divider().overlay(p.hairline)
            detailRow(icon: "mappin.and.ellipse", title: "停放位置", value: parkingSummary) { openSheet(.parking) }
        }
        .carCard(padding: 4, radius: 20)
    }

    private var doorsSummary: String {
        let windows = snapshot.security?.anyWindowOpen == true ? "车窗未关" : "车窗已关"
        let trunk = snapshot.security?.trunkOpen == true ? "后备箱已开" : ""
        return trunk.isEmpty ? windows : trunk
    }

    private var acSummary: String {
        guard let climate = snapshot.climate else { return "未知" }
        return climate.power == true ? String(format: "空调已开 · %.1f°C", climate.targetC ?? 22) : "空调已关"
    }

    private var parkingSummary: String {
        snapshot.location?.parkedLabel ?? snapshot.location?.title ?? "未知"
    }

    private func detailRow(icon: String, title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundStyle(p.text2).frame(width: 24)
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text)
                Spacer()
                Text(value).font(.system(size: 12, weight: .medium)).foregroundStyle(p.text2).lineLimit(1)
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(p.text3)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 行程页

    private var tripsPage: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                periodChip(.today)
                periodChip(.week)
                Spacer()
                Text(store.snapshot.vehicle.online == false ? "车辆离线，显示缓存" : "本地统计")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.text3)
            }

            tripSummaryCard
            weekChartCard
            recentTripsCard
        }
        .padding(.bottom, 16)
    }

    private func periodChip(_ period: TripPeriod) -> some View {
        Button {
            Task { await store.selectTripPeriod(period) }
        } label: {
            Text(period.label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(store.tripPeriod == period ? p.accentInk : p.text2)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(store.tripPeriod == period ? p.accent : p.surface2))
        }
        .buttonStyle(.plain)
    }

    private var tripSummaryCard: some View {
        let summary = store.trips.summary
        return HStack(spacing: 0) {
            summaryCell(title: "里程", value: String(format: "%.1f", summary.distanceKm), unit: "km")
            summaryCell(title: "行程", value: "\(summary.tripCount)", unit: "次")
            summaryCell(title: "耗电", value: String(format: "%.1f", summary.energyKwh), unit: "kWh")
            summaryCell(title: "电耗", value: String(format: "%.1f", summary.consumptionKwhPer100Km), unit: "kWh/100km")
        }
        .carCard(padding: 14, radius: 20)
    }

    private func summaryCell(title: String, value: String, unit: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(p.text).lineLimit(1).minimumScaleFactor(0.7)
            Text(unit).font(.system(size: 10, weight: .medium)).foregroundStyle(p.text3)
            Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(p.text2)
        }
        .frame(maxWidth: .infinity)
    }

    private var weekChartCard: some View {
        let buckets = store.trips.weekBuckets
        let maxValue = max(buckets.map { $0.distanceKm }.max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 12) {
            Text("近 7 天").font(.system(size: 14, weight: .bold)).foregroundStyle(p.text)
            if buckets.isEmpty {
                Text("暂无行程数据").font(.system(size: 13)).foregroundStyle(p.text3).frame(maxWidth: .infinity, minHeight: 90)
            } else {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(buckets) { bucket in
                        VStack(spacing: 6) {
                            Text(bucket.distanceKm > 0 ? String(format: "%.0f", bucket.distanceKm) : "")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(p.text3)
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(bucket.distanceKm > 0 ? p.accent.opacity(bucket.label == "今" ? 1 : 0.55) : p.surface2)
                                .frame(height: max(6, 82 * CGFloat(bucket.distanceKm / maxValue)))
                            Text(bucket.label).font(.system(size: 11, weight: .semibold)).foregroundStyle(bucket.label == "今" ? p.accent : p.text2)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .carCard(padding: 14, radius: 20)
    }

    private var recentTripsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("最近行程").font(.system(size: 14, weight: .bold)).foregroundStyle(p.text).padding(.bottom, 4)
            if store.trips.trips.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "car").font(.system(size: 24)).foregroundStyle(p.text3)
                    Text("暂无行程记录").font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text2)
                    Text("行程数据需要本地采样或后续接入官方行程接口。")
                        .font(.system(size: 11)).foregroundStyle(p.text3).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 100)
            } else {
                ForEach(store.trips.trips) { trip in
                    Button {
                        selectedTrip = trip
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(trip.dateLabel) · \(trip.timeRangeText)")
                                    .font(.system(size: 11, weight: .medium)).foregroundStyle(p.text3)
                                Text("\(trip.fromLabel) → \(trip.toLabel)")
                                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 3) {
                                Text(String(format: "%.1f km", trip.distanceKm))
                                    .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(p.text)
                                Text("\(trip.durationMin) 分钟" + (trip.consumptionKwhPer100Km.map { String(format: " · %.1f kWh/100km", $0) } ?? ""))
                                    .font(.system(size: 10, weight: .medium)).foregroundStyle(p.text3)
                            }
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if trip.id != store.trips.trips.last?.id {
                        Divider().overlay(p.hairline)
                    }
                }
            }
        }
        .carCard(padding: 14, radius: 20)
    }
}

// MARK: - 分段控件

struct CarSegmented<Value: Hashable>: View {
    let items: [(String, Value)]
    @Binding var selection: Value
    @Environment(\.carPalette) private var p

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.1) { item in
                Button {
                    selection = item.1
                } label: {
                    Text(item.0)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(selection == item.1 ? p.text : p.text2)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(selection == item.1 ? p.segActiveBg : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(p.segBg))
    }
}

// MARK: - 行程详情

struct TripDetailSheet: View {
    let trip: TripsPayload.Trip
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "行程详情", subtitle: "\(trip.dateLabel) · \(trip.timeRangeText)") { dismiss() }

                HStack(spacing: 8) {
                    Image(systemName: "mappin.circle.fill").foregroundStyle(p.accent)
                    Text("\(trip.fromLabel) → \(trip.toLabel)").font(.system(size: 16, weight: .bold)).foregroundStyle(p.text)
                }

                HStack(spacing: 10) {
                    metric("里程", String(format: "%.1f km", trip.distanceKm))
                    metric("时长", "\(trip.durationMin) 分钟")
                    metric("耗电", String(format: "%.1f kWh", trip.energyKwh ?? 0))
                }

                VStack(spacing: 0) {
                    row("平均速度", trip.avgSpeedKmh.map { String(format: "%.1f km/h", $0) } ?? "--")
                    Divider().overlay(p.hairline)
                    row("最高速度", trip.maxSpeedKmh.map { String(format: "%.0f km/h", $0) } ?? "--")
                    Divider().overlay(p.hairline)
                    row("出发 / 到达电量", "\(trip.startSocPct.map { String(format: "%.0f%%", $0) } ?? "--") → \(trip.endSocPct.map { String(format: "%.0f%%", $0) } ?? "--")")
                    Divider().overlay(p.hairline)
                    row("表显续航变化", trip.rangeDeltaKm.map { String(format: "%.0f km", $0) } ?? "--")
                    Divider().overlay(p.hairline)
                    row("动能回收", trip.regenKwh.map { String(format: "%.1f kWh", $0) } ?? "--")
                }
                .carCard(padding: 4, radius: 18)

                if let samples = trip.speedSamplesKmh, !samples.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("车速采样").font(.system(size: 13, weight: .bold)).foregroundStyle(p.text)
                        speedChart(samples)
                    }
                    .carCard(padding: 14, radius: 18)
                }
            }
            .padding(18)
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(p.text).lineLimit(1).minimumScaleFactor(0.7)
            Text(title).font(.system(size: 11, weight: .medium)).foregroundStyle(p.text3)
        }
        .frame(maxWidth: .infinity)
        .carCard(padding: 10, radius: 16)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(p.text2)
            Spacer()
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 42)
    }

    private func speedChart(_ samples: [Double]) -> some View {
        let maxValue = max(samples.max() ?? 1, 1)
        return HStack(alignment: .bottom, spacing: 6) {
            ForEach(Array(samples.enumerated()), id: \.offset) { _, value in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(p.accent.opacity(0.75))
                    .frame(maxWidth: .infinity)
                    .frame(height: max(4, 68 * CGFloat(value / maxValue)))
            }
        }
        .frame(height: 70, alignment: .bottom)
    }
}
