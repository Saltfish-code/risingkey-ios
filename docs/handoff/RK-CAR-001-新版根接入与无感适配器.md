# RK-CAR-001 新版根接入与无感适配器

状态：基本完成（2027-01-01：新增 CarRealHost「新版车控界面（真实数据）」入口，复用 SessionVault 会话；已实现 PresenceVehicleKeyBridge 与 PresenceAccountService；尚未做的是把新界面替换成 App 正式根与在新界面内嵌易盾登录）
涉及：`ios-spike/KeyPresenceApp.swift`、`ios-spike/SnapshotPanel.swift`、`ios-spike/CarUI/`、`ios-spike/Car/VehicleKeyBridge.swift`、`ios-spike/Car/AccountStore.swift`

## 背景

`feat/car-control` 分支在 0.97 基础上新增了：

- 车控/车辆/我的三页 SwiftUI 界面（`ios-spike/CarUI/`），目前只通过旧界面「我的 → 新供车控界面（预览）」用本地替身打开；
- 数据层与接口层（`ios-spike/Car/`）：`CarStore`、`CloudCarService`、`CarCloudClient`、`CloudCommandTable`、`CommandRunPolicy`、`TravelScene`、`ProbeRunner` 等；
- 两个协议：`VehicleKeyBridge`（钥匙/无感/RKE）与 `AccountServicing`（登录/账号）。

预览模式（`CarPreviewHost`）用 `MockCarService` + `PreviewVehicleKeyBridge` + `MockAccountService`，不发网络和蓝牙。正式接入需要把两个协议接到现有 `PresenceModel` 和真实登录链。

## 需要无感会话/集成时做的事

### 1. `VehicleKeyBridge` 适配器

新建 `PresenceVehicleKeyBridge`（建议放 `ios-spike/Car/` 或独立 Bridge 文件），`@MainActor final class`，持有 `PresenceModel.shared`：

| `VehicleKeyState` 字段 | 来源（0.97 位置，0.98 以定版为准） |
| --- | --- |
| `bleState` | `connecting` → `.connecting`；`linkUp && authDone` → `.authenticated`；`running`（扫描中）→ `.scanning`；`disconnected`/`authFailed` → `.disconnected`；其余 `.idle` |
| `connected` | `model.linkUp`（或 `linkUp && authDone`，按定版语义） |
| `passiveArmed` | `model.passiveEnabled` |
| `passiveActive` | `model.passiveEnabled && model.passiveHealthOK`（0.97 `KeyPresenceApp.swift:477-569`） |
| `sensitivity` | `KeySensitivity(clamping: model.sensitivityLevel)` |
| `lastAuthAt` | 现有认证成功时间（若没有，新增只读时间戳，不改逻辑） |
| `keyStatus` | 登录/查钥匙结果：`model.hasKeyID && model.currentKeyReady` → `.active`；否则按 `stage`/`keyPrepBlocked` 映射 |
| `validUntil` / `keyIdMasked` | 来自钥匙查询结果；没有就用「长期有效」/尾号打码，不能编造 |
| `healthLabel` / `healthIsWarning` | `model.passiveHealthLabel` / `!model.passiveHealthOK` |
| `lastError` | `model.rkeStatus` 或最近失败短句（脱敏） |

动作映射（只调用现有公开方法）：

- `setPassiveArmed(_:)` → `model.setPassiveEnabled(_:)`
- `setSensitivity(_:)` → `model.setSensitivityLevel(level.rawValue)`
- `rkeLock()` → `model.sendRKE(.lock)`；`rkeUnlock()` → `.unlock`；`rkeOpenTrunk()` → `.trunkUnlock`；`rkeSeek(durationSec:)` → `.search`；`rkeStopSeek()` 若现有 RKE 没有独立停止动作，返回 `.failed(.unknown)` 或按定版实现。
- 结果：把 `rkeStatus/rkeBusy` 的完成态换算成 `CarCommandReceipt`（channel `.ble`，id 用本地 UUID；**未确认/超时不得标 confirmed**）。

状态变化：`PresenceModel` 的 `@Published` 变化通过适配器转发到 `onStateChange`；不要从后台线程改 UI。

### 2. 真实 `AccountServicing`

新建适配器（例如 `PresenceAccountService`），复用现有链路，不在新 UI 重写：

- `sendCode(phone:)`：对应现有 易盾滑块 + `sendVCode`（`PresenceModel.swift` 的验证码流程；新 UI 的简单输入框不承载易盾，接入时需要把 `CaptchaView` 流程挂回来，或在 `AccountPageView` 的「获取验证码」处弹出原有验证页）。
- `login(phone:code:)`：`quickLogin` → `swapToken` → `getUserVehicles` → 单车自动 VIN/`queryKey`（现有 `PresenceModel.login/exchange/fetchVehicles/queryKey`，`KeyPresenceApp.swift:1720-1821+`）。
- 登录态恢复：从 `SessionVault.load()` 映射到 `AccountProfile`（`maskedPhone` 需从手机号脱敏，`name` 可用「R7 车主」）。
- `logout()`：调用现有 `cancelLogin()`/`SessionVault.clear()`；不要动车主授权/钥匙绑定。
- `AccountStore` 里的 `phone/code/countdown/error/info` 可以直接由适配器驱动；`avatar` 仅本地。

### 3. 真实数据装配与切根

在 `KeyPresenceApp`（或新文件里的装配函数）构造：

```swift
let api = RisingKeyAPI(deviceId: ...)   // 复用 SessionVault 恢复的 session
let client = CarCloudClient(api: api)
let service = CloudCarService(client: client, vin: model.normalizedVIN)
let store = CarStore(service: service, keyBridge: PresenceVehicleKeyBridge(model),
                     resolver: CloudCommandResolver(store: UserDefaultsCommandProfileStore()),
                     clientId: api.session.deviceHex)
```

切根时保留无感启动与生命周期（缺一不可）：

- `GarageAppDelegate` 的 `bootPassiveRuntime(launchReason:)` 保持原样；
- 新根 `.task` 里调用 `PresenceModel.shared.triggerAutoPrepareKey()` 与 `bootPassiveRuntime()`（参照 `SnapshotPanel.swift:243-244`）；
- 场景切换时继续调用 `model.recordPhase(phase)`（`SnapshotPanel.swift:272-273`）与 `R7Session.phase`；
- `GarageShortcuts` 的 `risingkey://garage/*` 快捷指令在 0.97 只显示预览，不直接发指令；新 UI 如需改由 `CarStore.send` 执行，单独评审；
- 旧 `GarageRoot` 建议保留为「无感与诊断」页面（可从新 UI 我的页进入），0.98 的实测/诊断/引导页都还在里面。

### 4. 云端与探测

- `CarCloudClient` 直接调用 `RisingKeyAPI.tsp`（本分支把 `private func tsp` 改成 `func tsp`，见 RK-CAR-002）。
- `ProbeRunner.configure(client:vin:clientId:)` 需要在真实根里注入同一个 `CarCloudClient` 和 `api.session.vin`，否则探测页提示「未接入云端会话」。
- `CloudCommandResolver` 只使用已在探测页确认的档位；未确认的指令在真实模式下会被 `CarStore` 拒绝并提示，不会走预览替身的第一候选。

## 验证

- `python Tests/LoginFlowChecks.py` 本机通过（28 项）。
- 0.98 现有离线测试（OfflineCases/Framer/Freshness/Rearm/AppStatus/Passive/BackgroundRuntime/Pairing）不退化。
- 实车无感回归清单不变；RKE 仍遵守「每连接一次动作、失败断开重连、不自动重试」。
