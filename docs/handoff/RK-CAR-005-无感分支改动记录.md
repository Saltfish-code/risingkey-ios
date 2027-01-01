# RK-CAR-005 · 无感分支统一改动记录

状态：生效（2027-01-01 建立）

本文件是 `feat/passive-unlock`（无感解锁分支）的**统一改动记录**。以后每轮本地提交都在这一个文件末尾追加条目，不再需要用户从会话窗口复制粘贴。

## 写法约定

- 每轮一条，按时间正序追加；写完不删除历史条目。
- 每条写清：日期/轮次、本地提交（或“本轮提交见 git log -1”）、改动文件（共享文件要列出改了哪些函数/位置）、离线测试及结果、需要 main 合入或适配的点。
- 需要 main 单独配合的接口/采集项另起 `docs/handoff/RK-CAR-006-*.md` 起的新文件，并在此处引用；不要改 `ios-spike/Car/`、`ios-spike/CarUI/`、`project.yml` 版本号、main、`feat/frontend`。
- 数据采集统一由旧界面「我的 → 车上调试 · 数据采集」进入；本分支只通过既有只读导出接口供 `DataCollection` 采集，不另建采集入口。
- 不写账号、手机号、VIN、设备标识、密钥、令牌或带个人信息的抓包。

## 条目

### 2027-01-01 · 分支接入与统一记录建立

- 提交：本轮提交（`feat/passive-unlock`，父提交 `a4f2f73`；见 `git log -1`）。
- 基线：从远端 `feat/passive-unlock`（当时与 `main` 同为 `a5fb089`，0.98 (107)）建立干净工作区；旧 `release-094@6e3bb05` 仅归档。
- 本地清理提交 `a4f2f73`：删除 `a5fb089` 树里 6 个畸形空路径（文件名被写成带引号和八进制转义的 0 字节重复项，Windows 下 `git worktree add` 会直接报 `invalid path`）：`docs/24` 的畸形空副本、`docs/25-车控与前端实施计划.md` 的畸形空副本、`docs/handoff/RK-CAR-001`～`RK-CAR-004` 的畸形空副本。有效 `docs/24`、`README` 等均保留。
- 本提交改动文件：
  - 新增共享/记录文件：`docs/handoff/RK-CAR-005-无感分支改动记录.md`（本文件，无感分支统一改动记录）。
  - 共享文件小改：`docs/handoff/README.md`（当前事项表新增 RK-CAR-005 一行，不改其他行）。
  - 共享文件小改：`docs/24-当前总结与车控新会话交接.md`（只更新顶部“一句话/仓库和版本现状”和“无感后续待办”，历史功能条目保留）。
- 离线测试：`python -X utf8 Tests/LoginFlowChecks.py` 29/29 OK；`git diff --check` 通过。本机无 Swift/Docker，未运行 Swift 离线用例和 iOS 编译（由集成会话/CI 负责）。
- 数据采集对接：`ios-spike/Car/DataCollection.swift` 已调用 `model.parkingCyclesText`（其末尾已包含只读影子统计与当前停车周期摘要）、`model.passiveHealthSummary`、`backgroundRuntimeReportText`、`fieldSummaryText`、`fullLog`、`smsSummary`、`rawDiagFileURLForExport`；本分支不改 DataCollection，无需 main 适配。
- 需要 main / 集成会话合入或适配：
  1. 应用本地提交 `a4f2f73` 的树清理（或等效删除 6 个畸形空路径）；否则 Windows 工作区无法正常 checkout `feat/passive-unlock` / `main`。
  2. `main` 的 `README.md` / `docs/handoff/README.md` 链接了 `docs/25-车控与前端实施计划.md` 和 `docs/handoff/RK-CAR-001`～`RK-CAR-004`，但 `a5fb089` 中这些路径只有畸形空占位（本清理后本地分支没有这些文件），需要车控/前端会话从源分支补回真实文档。
  3. `DataCollection` 已采集 `parkingCyclesText`（含影子导出），无需新增接口；后续如新增无感只读导出字段，会在此文件注明并由 main 合入 DataCollection。
