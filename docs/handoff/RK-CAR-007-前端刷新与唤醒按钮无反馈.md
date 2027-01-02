# RK-CAR-007 前端刷新与唤醒按钮无反馈

状态：已处理（0.102：刷新/唤醒按钮增加加载态、禁用防连点、wakeStatusText 与 60 秒唤醒结果提示；剩余大视觉由前端会话统一）
位置：
- `ios-spike/CarUI/ControlHomeView.swift:50`、`:194-209`（顶栏刷新图标）
- `ios-spike/CarUI/ControlHomeView.swift:165-181`（离线横幅 `offlineStrip` 的“唤醒”按钮）
- `ios-spike/Car/CarStore.swift:151-175`（`refreshSnapshot(showSpinner:)`）
- `ios-spike/Car/CarStore.swift:196-211`（`wakeUp()`）
记录日期：2027-01-02
反馈版本：0.101 (111) `a1f806b`
提出：真车使用反馈（车辆离线场景）
对接：前端会话（`feat/frontend`）；唤醒轮询时长需与集成会话确认

## 现象

0.101 (111) 装到真机后，车辆离线时在车控首页点刷新图标或离线横幅里的“唤醒”按钮，界面没有任何提示或动效。用户不知道点击有没有被受理，就连续点了好几次，过一会儿官方 App 显示车辆在线。

关键影响：无法判断点击是否受理、是否还在请求、是否已成功或失败，诱发重复点击和重复唤醒请求。

## 原因

### 刷新图标（`ControlHomeView.swift:194-209`）

- 点击时把 `syncing` 置为 `true`，执行 `await store.refreshSnapshot(showSpinner: true)` 后复位。
- 按钮标签始终是固定的 `Image(systemName: "arrow.clockwise")`，没有根据 `syncing` 或 `store.isLoadingSnapshot` 切换旋转动画、`ProgressView` 或禁用态。
- 成功、仍离线、失败都没有 toast 或轻提示，只有 `accessibilityLabel` 在变，视觉上看不出任何变化。
- `CarStore.refreshSnapshot(showSpinner:)`（`CarStore.swift:151-175`）已经维护了 `isLoadingSnapshot` 并写入 `lastError`，但界面没拿它做可见反馈，也没有完成提示。

### 唤醒按钮（`ControlHomeView.swift:165-181`、`CarStore.swift:196-211`）

- 按钮动作只有 `Task { await store.wakeUp() }`，没有绑定进行中状态，不显示 spinner 或“唤醒中”文案，也不禁用。
- `wakeUp()` 没有 `isWaking` 一类的状态和并发门控，连续点击会并发启动多个 `Task { await store.wakeUp() }`，发出多次唤醒请求。
- 请求发出后只有一条 `showToast("已发送唤醒请求，正在刷新车况")`；随后最多 5 次、每次间隔 1.5 秒（约 7.5 秒）刷新快照，期间没有状态变化。超时或车辆仍离线时没有最终提示，失败只弹出错误 toast。
- 实际上车辆要过一会儿官方 App 才显示在线，7.5 秒的等待窗口可能等不到，用户侧看到的就是“点了没反应”。

## 建议改法

本轮只记录，不改代码。以下留给前端会话统一修改，离线横幅和顶栏刷新图标需要共用一致的反馈，不要只改一处。

### 刷新图标

- 点击后立即进入可见进行态：旋转箭头动画或替换为 `ProgressView`，同时禁用防止连点。可复用 `store.isLoadingSnapshot`（或现有的 `syncing`）。
- 完成后给轻提示：“已刷新”“仍离线”或“刷新失败”，失败时读取 `store.lastError` 作为原因。
- 车辆在线状态以刷新后的 `snapshot.vehicle.online` 为准同步更新。

### 唤醒按钮

- 进行中显示“唤醒中…”加 `ProgressView`，并禁用按钮。
- 在 `CarStore` 增加 `@Published private(set) var isWaking`（或等价状态）与并发保护：已在唤醒中时直接忽略新的调用；用 `defer` 复位状态。
- 结束时明确提示：“车辆已在线”“已发送唤醒请求，请稍候查看”或失败原因。
- 是否延长当前的 5 × 1.5 秒轮询由前端/集成会话一起确认（这条需与集成会话确认），保证在车辆实际唤醒耗时内有最终结果提示。

### 不在范围内

- 本轮只记录，不改任何 Swift、配置或测试代码。
- 不涉及 `KeyPresenceApp.swift` 无感/恢复/健康/重连/RSSI/Rearm 逻辑。

## 验证方式

改完后在真车或可复现离线的环境逐项确认：

1. 车辆离线时点刷新图标：立即看到旋转或加载态且按钮禁用，完成后出现明确结果提示；连点只触发一次请求。
2. 点“唤醒”：按钮立即变为“唤醒中…”并禁用，出现请求受理提示；完成或超时后提示状态；连点不会发出多个唤醒请求。
3. 车辆随后在线或刷新成功时，提示和在线状态同步更新；失败时有错误提示。
4. 可选：VoiceOver 下可访问性标签同步反映进行中和完成状态。
