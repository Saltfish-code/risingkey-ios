# RK-CAR-002 既有文件的最小改动清单

状态：记录（合并/复审时对照）
分支：`feat/car-control`（基于 0.97 `19aaef7`）

本分支尽量只新增文件；下面是对既有文件的全部改动，合并 0.98 时按点核对即可。

## 1. `ios-spike/RisingKeyAPI.swift`

- 第 151 行：`private func tsp(...)` → `func tsp(...)`。
- 原因：新文件 `ios-spike/Car/CarCloudClient.swift` 通过 `api.tsp` 发 TSP 请求（车况、车控、场景）。
- 影响：`Tests/LoginFlowChecks.py` 里 `transport.data(for: req)` 计数仍为 4，已在本机通过；没有改任何请求头、签名、主机名或已有接口。

## 2. `ios-spike/SnapshotPanel.swift`

- `GarageRoot` 增加 `@State private var carUI = false`。
- 「我的」页 `List` 顶部增加 `Section("车控")`：按钮「新版车控界面（预览）」，点击设 `carUI = true`。
- 根视图 modifier 增加 `.fullScreenCover(isPresented: $carUI) { CarPreviewHost() }`。
- 影响：仅多一个预览入口；不改变无感开关、诊断、登录、快捷指令等任何逻辑。

## 3. `project.yml`

- `preBuildScripts` 末尾追加两个新测试的编译与运行（不改原有检查顺序）：
  - `Tests/CarCommandChecks.swift`：`CarJSON + CarCommand + CommandRunPolicy`。
  - `Tests/CarCloudChecks.swift`：`CarJSON + CarModels + CarCommand + CloudCommandTable + CommandRunPolicy + CommandResultParsing + CarSnapshotMapper + TravelScene + ProbeHarness`。
- 新目录 `ios-spike/Car/`、`ios-spike/CarUI/` 由现有 `sources: ios-spike` 自动包含，无需改 targets。

## 4. 未改但需要知道的文件

- `RemoteCommand.swift` / `RemoteGate.swift`：保持原样，仅作为旧离线样本；新逻辑在 `Car/`。
- `KeyPresenceApp.swift`、`PassivePolicy.swift`、`RearmPolicy.swift`、`BackgroundRuntime.swift`：未改。
- 本机新增 `.github/workflows/branch-build.yml`（未推送，需 workflow 权限，见 RK-CAR-003）。

## 5. 新文件清单

- `ios-spike/Car/`：`CarJSON.swift`、`CarModels.swift`、`CarCommand.swift`、`CommandRunPolicy.swift`、`CloudCommandTable.swift`、`CarCloudClient.swift`、`CarService.swift`、`CarSnapshotMapper.swift`、`TravelScene.swift`、`CarTrips.swift`、`CommandResultParsing.swift`、`ProbeHarness.swift`、`ProbeRunner.swift`、`VehicleKeyBridge.swift`、`MockCarService.swift`、`CarStore.swift`、`AccountStore.swift`
- `ios-spike/CarUI/`：`CarTheme.swift`、`CarComponents.swift`、`CarRootView.swift`、`ControlHomeView.swift`、`VehiclePageView.swift`、`SmartClimateView.swift`、`TravelViews.swift`、`CarSheets.swift`、`ProbeSheet.swift`、`AccountPageView.swift`、`CarPreviewHost.swift`
- `Tests/`：`CarCommandChecks.swift`、`CarCloudChecks.swift`
- `docs/`：`25-车控与前端实施计划.md`、`research/01..05`、`handoff/RK-CAR-001..003`
