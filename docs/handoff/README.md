# 跨会话协作说明

本目录用于记录**本分支（`feat/car-control`）需要其他会话配合的改动**，以及**其他会话改了无感/既有前端后本分支需要跟进的事项**。

## 约定

- 一个事项一个文件，命名 `RK-CAR-三位编号-简述.md`。
- 文件开头写状态：`待处理` / `进行中` / `已处理（提交 xxx）` / `已否决`。
- 写清：位置（文件:行）、原因、建议改法、验证方式、对接人/会话。
- 不写账号、手机号、VIN、设备标识、密钥、令牌或带个人信息的抓包。
- 本分支只承诺不改：`KeyPresenceApp.swift` 无感/恢复/健康/重连/RSSI/Rearm 逻辑（约 `:1974-3600,4150-4295`）、`PassivePolicy.swift`、`RearmPolicy.swift`、`BackgroundRuntime.swift` 及对应 checks。

## 当前事项

| 编号 | 文件 | 状态 | 一句话 |
| --- | --- | --- | --- |
| RK-CAR-001 | [RK-CAR-001-新版根接入与无感适配器.md](RK-CAR-001-新版根接入与无感适配器.md) | 待处理 | 把新 UI 的 `VehicleKeyBridge` / `AccountServicing` 接到 `PresenceModel` 与真实会话，并切换根视图 |
| RK-CAR-002 | [RK-CAR-002-既有文件改动清单.md](RK-CAR-002-既有文件改动清单.md) | 记录 | 本分支对 `RisingKeyAPI.swift`、`SnapshotPanel.swift`、`project.yml` 的最小改动 |
| RK-CAR-003 | [RK-CAR-003-分支编译工作流.md](RK-CAR-003-分支编译工作流.md) | 已处理 | `branch-build.yml` 已写入 `feat/car-control` 分支（`68ed912` 起），用于离线测试与 macOS 编译检查 |
