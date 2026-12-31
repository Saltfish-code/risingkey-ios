# 05 SwiftUI 集成地图（0.97 / feat/car-control）

> 结论：当前是“`PresenceModel` 单例 + `GarageRoot` 自绘三栏”。v6 UI 可整体替换展示层；无感/RKE 不散进新 View，先给 `PresenceModel` 加窄接口（钥匙/连接/无感/RKE/账号），0.98 无感改动只落现有逻辑文件。`ios-spike/Car/` 已有云端车控/场景/快照原型接口，可作底座，UI 未接线。

## 1. 启动与界面结构
- 入口：`KeyPresenceApp.swift:16` `@main KeyPresenceApp` + `GarageAppDelegate`，`WindowGroup { GarageRoot() }`（`:23-25`）；冷启动不结束 Live Activity（`:21`）。
- 代理/场景：`GarageShortcuts.swift:22-67`。`didFinishLaunching` 记启动来源（bluetooth/location/userLink/backgroundLaunch/userOpen）并 `Task{@MainActor in PresenceModel.shared.bootPassiveRuntime(launchReason:)}`（`:27-43`）；Quick Action/Scene 通过 `GarageShortcuts.shared.open/pending` 转 `GarageRoute`（`:7-20,45-67`）。
- 全局模型：`KeyPresenceApp.swift:286-287` `@MainActor final class PresenceModel: ObservableObject`（单例）。状态：登录/会话（`:291-326` phone/vcode/vin/stage/codeStatus/vehicleChoices）；扫描字段（`:360-399` suffix/running/link/band）；钥匙准备（`:399-407` handshakeLoaded/keyPrep*/queryPrepIdentity）；RKE/连接（`:409-442` authDone/rke*/linkUp/connecting/authFailed）；无感/后台（`:451-601` autoRearm*/passiveEnabled/passiveStatus/sensitivityLevel）。`init` 恢复/订阅（`:998-1075`）；入口 `bootPassiveRuntime`（`:2581-2593`）。
- 根 UI：`SnapshotPanel.swift:5` `GarageRoot`（持有 keyLink/session/model、`GarageShortcuts.shared`，`:6-27`）。自绘 Tab `enum Tab{controls,info,account}`（`:10`），`TabView` 隐藏系统 tabbar + 底部 `HStack`（`:136-233`）。
- 职责：`controls`（`:29-107`）首页/钥匙/无感健康/引导/概览；`information`（`:109-135`）能量+车况+停车/行程；`account`（`:148-226`）账号、`AccountPanel`+钥匙、通知隐私、高级调试（`R7View` 实测、`LocalControls` 预览、`AdvancedView` 诊断）、诊断/后台报告。
- 旧“车控”预览：`LocalControls.swift:24` 纯本地模拟；入口 `catalog` sheet（`SnapshotPanel.swift:185-187,253`）。快捷预览 `Shared/GarageRoute.swift:3-27`（status/lock/unlock/climate/locate）+ `openPreview`（`:419-427`）只显示 banner。
- 替换：整体换 `GarageRoot`；保留 `KeyPresenceApp.swift:23-25` 入口与 `PresenceModel.shared`。

## 2. 登录/会话
- `RisingKeyAPI.swift`：`Session` 字段 `deviceId/udid/tspToken/capiToken/deviceHex/vin/keyId/userId/tenantCode`（`:8-19`）；`APIError`（`:41-53`）。请求 `capi()`（`:56-95`）/`tsp()`（`:151-201`），头含 x-sign/x-token/t-*/roewe sign（CAPI `:97-149`，TSP `:151-199`）。接口：`sendVCode/quickLogin/loginForm/swapToken/getUserVehicles/whiteBoxInit/queryKey/downloadKey/timeSync/generateBleCalibration/getEncryptKey/authorPost`（`:204-336`）。主机名来自 `NativeConfig`（`:4-6`）；签名/加密走 CryptoUtils+生成配置。
- `NativeConfig.swift:3-7` 仅公开 `acpBase/capiBase/authorBase`。`Tests/NativeConfigChecks.sh:9-16` 要求 gitignored `ios-spike/NativeConfig.generated.swift` 提供 `capiAppKey/capiHmacKey/capiAesKey/authorSecret`，且不得回流到 `NativeConfig.swift`（不输出值）。
- `SessionVault.swift:5-47`：Keychain `service=com.risingkey.presence.session/account=capi`，`AfterFirstUnlockThisDeviceOnly`；保存/加载/清理字段同 Session。
- `LoginPolicy.swift`：`SMSVerification`（`:4-17`）、`VerificationAttempt`（`:20-35`）、`LoginForm.body`（`:37-47`）、`LoginStage`（`:49-85`）、`LoginReply` 解析 token/车辆/短信脱敏/`keyMaterial`（`:87-399`）、`LoginIdentity`（`:401-412`）、`VehicleChoice+vehicles(from:)`（`:444-475`）。
- `OwnerAccess.swift:35-128`：`OwnerService` 协议（`:27-33`）+ 本地授权状态机（无真实网络实现）。
- PresenceModel 入口（行号）：`run:1359`；登录 `login:1720`；换凭证 `swapToken:1767`；车辆 `fetchVehicles:1753`；查钥匙 `queryKey:1821`；下载/准备 `startAutoPrepareKey/handleLoadedAuxiliary...:1216-1509`、`rememberLoadedKey:1238`；恢复/清理 `SessionVault.load:1021-1120`、`cancelLogin:1583`、`invalidateIdentity:342-357`。UI 绑定：`AdvancedView` 调 login/fetch/query/download（`KeyPresenceApp.swift:239-266`）。

## 3. 无感/RKE 边界
- `IccdBleClient.swift:11`：CoreBluetooth 中央/外设/广播。入口 `init/connect(to)/connect(peripheralID)/disconnect/disconnectForReconnect/requestConnectionRSSI/startRKE/startRangingAdvertise/stopRangingAdvertise`（`:92-340`）；回调 `onLog/onFrame/onLinkChange/onFailure/onProgress/onNotifyDiag/onPairingCodeHint/onRawDiag/onRKE/onRangingAdvertise/onConnectionRSSI/onRestoreState`（`:19-41`）；内部 `LinkAttemptTracker`+超时+队列连接（`:49-80`）。
- `IccdHandshake.swift:8`：握手/密钥（ks/keyId/kr/vrnd/prnd/k2/cardiv/authenticated），入口 `handleCarAPDU/buildGetProcessDataResponse/deriveK2/computeS1/buildAuthResponse`（`:43-176`）。`IccdSessionKeyProvider` 暴露 `k2/iv`（`IccdBleClient.swift:5-8`）。
- `IccdCommands.swift:4`：RKE 枚举 `unlock/lock/trunkUnlock/trunkLock/search`（`:6-9`）；命令构造 `rkeChallenge/rke/appStatusNotify/.../ranging*/rtc*`；`rkeToken/rkeLabel`（`:133-154`）。
- `RKEFlow.swift:6`：事件 `started/challengeOk/actionSent/result/timedOut/failed`（`:10-17`）；入口 `start/handle/expire/expireResult/reset`（`:56-136`），单次挑战后单动作。
- `PassiveEntry.swift`：授权数字钥匙被动进出抽象（当前无生产 provider）。日常 BLE 无感策略在 `PassivePolicy.swift`：`PassivePolicy`（`:5-66`）、`PassiveHealthLevel+PassiveHealthPolicy`（`:69-126`）、`AwayRebuildPolicy`（`:128-172`）、`BackgroundRearmBudget`（`:177-207`）、`LinkAttemptTracker`（`:209-266`）。
- PresenceModel 关键成员/方法：连接 `disconnect:2350`、`connectIccd:2392`（`startIccdConnect:2396`）；RKE `sendAppStatus:2466`、`sendRkeChallenge:2474`、`sendRKE:2485`、`handleRKEEvent:2497`；无感 `bootPassiveRuntime:2581`、`setPassiveEnabled:2632/2636`、`maybeAutoEnableDailyPassive:2687`、`markPassiveDisabled:2695`、`startPassiveRuntimeIfNeeded:2734`、`passiveHealthCheck:2932`、`observeAutoRearm:2080`、`observeAwayRebuild:2178`、`handleConnectionRSSI:1974`、`toggle:3258`。状态：`passiveEnabled/passiveStatus/sensitivityLevel:459-462`，`lastCarFrameAt/lastConnRSSIAt:581-582`，`linkUp/connecting/authDone/authFailed/targetFresh/everSawTarget/rangingAdvertiseStatus:409-416`，`rkeStatus/rkeBusy/rkeActionUsed:410-412`。
- 新 UI 最小接口（先定义后接 0.98）：`KeySessionState`(stage/keyReady/keyStatus/vin/vehicleChoices+login/fetch/query/download/cancel)、`PassiveRuntimeState`(passiveEnabled/status/health/summary/sensitivity+setPassiveEnabled/setSensitivity)、`BleRkeState`(linkUp/connecting/authDone/rssi/lastAuth/rkeStatus/rkeBusy+connect/disconnect/sendRKE)；适配器临时包 `PresenceModel`。
- 约束：`PresenceModel` 为 `@MainActor`（`:286`）；RKE 需 `canRKE/authDone/handshake.vrnd/linkUp/keyReady`（`:2474-2494`），`RKEFlow` 单次挑战后单动作；连接代际防旧回调（`LinkAttemptTracker`，`PassivePolicy.swift:209-266` / `IccdBleClient.swift:54`）；`@Published` 仅主线程改。

## 4. 测试组织
- preBuild：`project.yml:21-69`。bash：`BuildReportChecks.sh`、`NativeConfigChecks.sh`；Python：`LoginFlowChecks.py`；`swiftc -parse-as-library`：PhoneEncoding/RKE/SecondaryKeyGuide/Reminder/Owner+Entry/Remote；`cat|xcrun swift -`：Login/ScanPolicy+FieldGuide/BlePolicy/VehicleData/Framer/Freshness/Rearm/AppStatus/Passive/BackgroundRuntime/Pairing。
- CI：`build-ios.yml`（main）Linux `swift:6.0` 跑 VehicleData+HomeStatus；macOS xcodegen+xcodebuild 打包。`offline-cases.yml` Linux `swift:6.0` 跑 OfflineCases/Framer/Freshness/Rearm/AppStatus/Vehicle+Home/Passive/BackgroundRuntime/Pairing。`branch-build.yml`（feat/car-control）Linux 跑 `CarCommandChecks`（若存在），macOS 未签名编译。
- 新纯 Foundation 逻辑：源码放 `ios-spike/`（自动进 target）；测试放 `Tests/*Checks.swift`。少依赖 `cat 源... Tests/XChecks.swift | swift -`；多文件 `swiftc -parse-as-library ...`（Linux 去掉 xcrun/SDK）。
- Linux `swift:6.0`：CI 已验证 VehicleData/HomeStatus/OfflineCases/Framer/Freshness/Rearm/AppStatus/Passive/BackgroundRuntime/Pairing/CarCommand；`Tests/*.swift` 无 UIKit/CoreBluetooth/CoreLocation/ActivityKit/SwiftUI import，其他纯 Foundation checks 多数可按依赖拼接入容器。非容器 Swift：`LoginFlowChecks.py`（Python）、`BuildReportChecks.sh/NativeConfigChecks.sh`（bash/git/grep/xcrun）。

## 5. RemoteCommand / RemoteGate
- `RemoteCommand.swift`：离线候选样本，非已验证生产协议。case：`acSwitch/acTarget/lock/unlock/rearWindowHeat/seatHeating/seatVent/seek/silentUnlockTrunk/sunShade/window`（`:9-11`）；`commandType`（`:13-27`）；`candidateBody` 生成 `Body(application,clientId,needSendMsg,timestamp)`，仅本地拼装/夹紧，座椅掩码/锁值/字段待核实（`:36-58`）。`RemoteResponse` 仅 envelope 解码与回读匹配，不推断执行成功（`:64-123`）。
- `RemoteGate.swift`：单会话门禁（单调时钟）。单 pending、30s 冷却、10s 回读窗口；拒绝 signalLost/非法触发/锁车 occupied!=false；只接受匹配回读；超时/未知进 `needsReview`，人工确认后不重发（`:4-58`）。
- 复用：复用 `RemoteGate` 门禁思想/“回读才确认”；`RemoteCommand` 仅字段参考。正式云端命令走 `Car/CloudCommandTable.swift + Car/CarCloudClient.swift + Car/CommandRunPolicy.swift`（已有 commandType/候选 application/提交轮询/脱敏）。

## 6. 最小冲突接线方案
- 新目录（不改现有无感逻辑）：`ios-spike/UIV6/`（视图）、`ios-spike/CarControl/`（ViewModel/适配器，包装 CarCloudClient/CloudCommandTable/CommandRunPolicy/TravelScene/CarSnapshotMapper）、`ios-spike/Bridge/`（PresenceModel 协议适配器）。
- 根替换点：`KeyPresenceApp.swift:23-25` 把 `GarageRoot()` 换成新根视图（仍注入 `PresenceModel.shared`）；旧容器 `SnapshotPanel.swift:5-233` 可整体退役；旧预览入口 `SnapshotPanel.swift:185-187,253,419-427` 可移除/降级；`GarageShortcuts.swift:22-67` 保留启动/Quick Action 桥接。`project.yml:16-19` 已递归包含 `ios-spike/Shared`，新增 swift 文件通常无需改工程配置。
- 零/小改动原则：新 UI 不碰 `IccdBleClient/RKEFlow/PassivePolicy/RearmPolicy/BackgroundRuntime`；只调 `PresenceModel` 现有公开方法（`setPassiveEnabled/setSensitivityLevel/connectIccd/disconnect/sendRKE/login/fetchVehicles/queryKey/downloadKey/cancelLogin`）和读已发布状态。必须补接口时，只加 `PresenceModel` 薄包装/只读属性。
- 0.98 合并注意点：batch053 已含 `PassivePolicy.swift/PassiveEntry.swift/BackgroundRuntime.swift/RearmPolicy.swift/KeyPresenceApp.swift` 及 `PassiveChecks/BackgroundRuntimeChecks/RearmChecks`（高冲突）。本侧不改 `KeyPresenceApp.swift` 无感循环/恢复/健康/RSSI/Rearm（约 `:1974-3600,4150-4295`）及上述策略文件/checks；先落 UI/Car/纯 Foundation 测试，合并后只在适配器单点对齐 0.98 API。

## 7. project.yml / 构建配置
- sources：`project.yml:16-19` 自动包含 `ios-spike`、`Shared`（新 Swift 文件自动进 target）。
- Info.plist：`project.yml:73-120`。显示名 `CFBundleDisplayName=无感验证`（`:80`）；版本 `0.97` / build `106`（`:82-83`）；`RKShortCommit` 由 CI 注入。
- 权限/后台：`UIBackgroundModes=[bluetooth-central, bluetooth-peripheral, location]`（`:115`）；定位 WhenInUse/Always（`:116-117`）；运动（`:118`）；蓝牙 Always（`:119`）；`NSSupportsLiveActivities=true`（`:120`）。
- 其他：URL scheme `risingkey://`（`:87-90`），Quick Actions 锁车/解锁/空调/寻车（`:91-107`），Widget `PresenceWidget` 嵌入（`:122-141`）。