# RK-CAR-004 车上数据采集与两条分支的协作规则（2027-01-01）

状态：生效
适用：main（集成）、`feat/passive-unlock`（无感优化）、`feat/frontend`（前端优化）

## 1. 车上数据采集：旧界面 →「我的 → 车上调试 · 数据采集」

- 实现：`ios-spike/Car/DataCollection.swift`（`CarDebugCenter`）+ `ios-spike/CarUI/DebugDataView.swift`（`CarDebugHost` / `DebugDataView`）；入口在 `SnapshotPanel.swift`「我的」页的「车控」分组。
- 只读：不发送任何车控指令；探测记录只来自用户在「车控联调」里的主动试发。
- 「一键采集（无感 + 云端只读）」收集：
  - 无感（读取 `PresenceModel` 的只读导出，不改无感状态）：`passiveHealthSummary`、`parkingCyclesText`（含影子摘要）、`backgroundRuntimeReportText` + 事件明细、`fieldSummaryText` + `fullLog`、`smsSummary`、原始诊断 `RisingKeyRawDiag.log`、环境/连接/RKE 状态。
  - 云端（从 `SessionVault` 构造独立 `RisingKeyAPI` + `CarCloudClient`，不需要改 `PresenceModel` 的私有 api）：`car/api/app/currentVehicle`、`car/vehicle/getEntireCarInfo?vin=`、`biz/cvl/shadow/getCarStatus?vin=`、`cti/api/travel/scene/list/v2?vin=`、每个场景的 `detail/v2?sceneId=`。
  - 车控联调探测记录（`ProbeRunner.records`）。
- 输出：「复制全部」「分享全部」生成一个文本包（`RisingKey 数据采集包`），包含 `==== 标题 ====` 数据段；每个数据段可单独复制/分享、展开预览。
- 隐私：只在本机生成，不上传；含位置坐标/尾号/蓝牙原始诊断，只发给用户自己或可信对象，不要贴到公开仓库或群聊。
- 用户把文本包发回给集成会话即可；无感/前端分支如需额外数据，先在各自分支加只读导出，再由 main 合并后进入采集包（不要另起第二套采集入口）。

## 2. 分支模型

| 分支 | 职责 | 起点 |
| --- | --- | --- |
| `main` | 集成主干：车控接口层（`ios-spike/Car/`）、新版界面（`ios-spike/CarUI/`）、无感 0.98、数据采集页、`project.yml` 版本（0.98 / 107）、`docs/25`、`docs/research/`、`docs/handoff/`、CI 工作流 | — |
| `feat/passive-unlock` | 无感解锁优化（`KeyPresenceApp.swift` 无感部分、`PassivePolicy`/`RearmPolicy`/`BackgroundRuntime`/`FieldSession`/`IccdBleClient`/`BlePresenceScanner`、无感测试、相应文档） | 从当前 main 拉出 |
| `feat/frontend` | 前端修改优化（`ios-spike/CarUI/*`、`CarStore` 展示字段、主题/组件、UI 相关测试） | 从当前 main 拉出 |

- 两条分支都在本地提交，**不直接 push、不改 `main`、不改版本号**；完成后把提交号、改动文件、测试结果发回给用户/集成会话，由 main 合入。
- 文件归属：`feat/passive-unlock` 不动 `Car/`、`CarUI/`、`project.yml`（自己的测试如需注册，先在 `docs/handoff/` 写出来）；`feat/frontend` 不动 `Car/` 接口层、无感文件、`project.yml`、`docs/24`。
- 共享文件（`KeyPresenceApp.swift`、`SnapshotPanel.swift`、`project.yml`、`README.md`、`docs/24`、`Tests/LoginFlowChecks.py`）只做必要的增量小改，由 main 合并时收口。
- 版本号只在 main 上改；合入后 main 推远程触发 `build-ios.yml`，产物命名 `KeyPresence-<version>-<sha7>.ipa`（当前 0.98 / 107）。

## 3. 数据采集后集成会话会做什么

1. 根据采集包核对车况字段语义（锁、门窗、胎压、充电、空调、座椅、在线/时间）与场景 `detail` 的 `functionCode/paramArray`。
2. 在「车控联调」里让用户按 `docs/research/02` 顺序逐条试发 `application` 候选，确认后写入已确认档位并补 `CommandResultClassifier` 码表。
3. 把 0.98 实车数据（停车周期、影子摘要、原始诊断）交给 `feat/passive-unlock` 优化，把 UI 反馈交给 `feat/frontend`。
