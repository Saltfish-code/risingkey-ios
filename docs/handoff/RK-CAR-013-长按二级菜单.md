# RK-CAR-013 长按二级菜单（D4-10）

- 状态：待处理（交前端会话）
- 位置：`docs/handoff/RK-CAR-013-长按二级菜单.md`
- 来源：`RK-CAR-012` 待优化项 D4-10（长按二级菜单）
- 日期：2027-01-02
- 对接：`feat/frontend` ↔ `main` 集成

## 现状

- 首页底部四个快捷位在 `ios-spike/CarUI/ControlHomeView.swift` 的 `quickSlots`：锁车、车窗、后备箱、寻车。
- 锁车位是 `HoldOrTapButton(holdDuration: 0.6)`：单击上锁（已锁时提示长按解锁），长按 0.6 秒解锁，解锁前没有二次弹窗（长按本身作为确认）。
- 车窗、后备箱、寻车为普通按钮；后备箱有自绘确认弹窗，寻车走云端 `seek.start/seek.stop`（0.105 起不再走蓝牙 RKE）。
- 下拉刷新已上线（首页、车辆页）；页面内已有自绘确认弹窗 `CarConfirmDialog`，高优先级高风险动作（解锁、后备箱、寻车）统一走 `CarStore.send`，不要绕过它直接拼请求。
- 0.105 起移除顶部回执横幅，指令结果只通过底部轻提示 Toast + 页面内按钮/图标状态反馈；未确认复核用顶部警示图标打开弹窗。

## 目标

长按快捷位图标弹出对应二级动作面板，减少“进弹层再操作”的层级；面板只放已确认可用的车控指令，不新增伪造能力。

## 建议范围

| 入口 | 长按面板内容 | 说明 |
| --- | --- | --- |
| 锁车 | 推荐：**不做长按菜单**，保留现有长按解锁 | 锁车长按解锁是已有真实交互，再叠加菜单容易误触。若产品坚持统一长按菜单，建议把长按菜单设为“上锁 / 解锁 / 数字钥匙”，并把解锁移到菜单内做二次确认，同时同步改 `accessibilityHint` |
| 车窗 | 全部关闭 / 全部通风 / 全部打开 | 走 `CarCommand.windows(action: .close/.vent/.open, targets: Set(CarWindow.allCases))`；目前 `CarCommand.validated()` 只接受四窗全集，不支持单窗 |
| 后备箱 | 打开后备箱 / 查看车门车窗状态（打开 `tiresDoors` 弹层） | 打开后备箱保留现有 `CarConfirmDialog`；不要提供“关闭后备箱”，云端只确认开启 |
| 寻车 | 闪灯鸣笛 30 秒 / 停止寻车 | 走 `store.send(.seek(start: true, seconds: 30))` 与 `store.send(.seek(start: false, seconds: 0))`（云端）；寻车中再次长按给“停止寻车” |
| 空调 / 智慧空调行 | 打开智慧空调 / 空调开启 / 空调关闭 | 只用已确认字段；若长按菜单做不了，至少保留右侧箭头与点击进页 |
| 充电区域（可选） | 长按打开充电控制弹层 | 打开 `ChargingSheet`，不在菜单里直接发充电启停 |

## 交互规范

- 长按阈值 0.5–0.6 秒，与现有 `HoldOrTapButton` 保持一致；触发时按 `appearance.hapticsEnabled` 给触感反馈。
- 二级面板用项目内自绘表面/圆角卡片风格（延续 `CarConfirmDialog` 的遮罩与配色），避免系统 action sheet 在深色/浅色下配色不一致；面板出现时禁用底层页面滚动与手势，点击遮罩或下滑取消。
- 不要和“下拉刷新”冲突：长按纵向起点在快捷位/卡片内时先进入长按计时，页面滚动开始则取消长按。
- 高风险动作（解锁、打开后备箱、寻车）在二级面板内仍需要二次确认弹窗；高风险按钮不要做成单击直接执行。
- **D5-14 Face ID 联动**：0.105 起 `AppearanceStore.faceIDConfirmEnabled`（账号页开关，默认关）与 `BiometricGuard.authorize(reason:)` 已存在。二级面板里的解锁、打开后备箱动作在调用 `store.send` 前也必须检查该开关并做 `await BiometricGuard.authorize(...)`，失败或取消时不发指令并提示。
- 无障碍：除长按手势外，每个快捷位提供 `accessibilityAction(named: "更多操作")`（或等价动作）打开同一面板，保证 VoiceOver 可用。

## 验收

1. 真机“系统浅色/深色 × App 日间/夜间”四种组合下：长按车窗、后备箱、寻车（以及可选的锁车/空调）出现对应二级面板，样式与现有弹层一致，无黑底黑字/文字被遮。
2. 面板内每个动作都调用 `CarStore.send` / `sendSequence`，并保留现有确认与失败/超时 Toast 流程；不出现顶部回执横幅。
3. 锁车长按行为按上面拍板后的方案执行，单击/长按/下拉刷新/页面滚动互不误触。
4. 开启 Face ID 开关后，二级面板内解锁/后备箱动作先弹系统验证，取消或失败不发送指令；关闭时保持现有行为。
5. VoiceOver 能找到“更多操作”动作并打开同一面板。

## 参考文件

- `ios-spike/CarUI/ControlHomeView.swift`（quickSlots、HoldOrTapButton、handleLockTap/handleLockHold、trunkConfirmOverlay）
- `ios-spike/CarUI/CarComponents.swift`（CarConfirmDialog、CarToastLayer、CarIcon）
- `ios-spike/Car/CarCommand.swift`、`ios-spike/Car/CarStore.swift`（命令与门禁）
- `ios-spike/CarUI/CarTheme.swift`（AppearanceStore.faceIDConfirmEnabled）、`ios-spike/CarUI/BiometricGuard.swift`
