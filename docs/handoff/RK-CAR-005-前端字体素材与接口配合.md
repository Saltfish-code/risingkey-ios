# RK-CAR-005 · 前端字体、图片素材与接口配合

状态：已完成前端可做部分（2027-01-01）；剩余仅依赖真车/接口确认

> 2027-01-01 集成处理（main）：
> - 字体：`ios-spike/Fonts/` 已加入子集 ttf（NotoSansSC-400/500/600/700、Manrope-500/600/700/800），`project.yml` 与 `Info.plist` 注册 `UIAppFonts`；`CarTheme.swift` 提供 `Font.car(_:weight:)` / `Font.carNumber(_:weight:)`；CarUI 里所有文字（含 Text/Button/TextField）已换成 `.car` / `.carNumber`（数字用 Manrope；SF Symbols、ButtonStyle 容器、等宽调试文本保留系统字体）。
> - 图片：`Art.xcassets` 已加入 `R7White` / `R7Black`（首页车图按主题切换）、`R7TopDark` / `R7TopLight`（车辆页俯视车图）、`ACCabinLight` / `ACCabinDark`（智慧空调页座舱图）。
> - 座舱热区：`SmartClimateView` 改成原厂座舱图 + 按原型坐标摆放的 6 个热区（前/后除雾、主副驾加热/通风，座椅带三格档位条），移除原除雾/座椅卡片；前风挡除雾仍为本地演示开关并提示待真车确认，后窗除雾与座椅走现有命令。
> - 首页告警：`ControlHomeView` 增加低电（≤15% 且未充电）、胎压（<2.0 / >2.9 bar）、12V（<12.0 V）提醒图标与「车辆需要关注」居中弹窗（查看车辆 / 知道了），离线唤醒条保留。
> - 仍待真车或接口确认：前风挡除雾命令类型、官方执行记录接口、真实账号登录（RK-CAR-001）。
位置：`ios-spike/CarUI/`、`ios-spike/Car/CarCommand.swift`、`ios-spike/Car/CloudCommandTable.swift`
提出：`feat/frontend` 前端优化

## 原因

本轮按原型 v6/v7 调整了原生界面的导航、首页与出行时间编辑，没有改 `ios-spike/Car/` 接口层和命令表。下面几项需要集成会话配合。

## 1. 字体资源

原型使用中文 Noto Sans SC、数字和英文 Manrope，当前 `CarUI` 全部走系统字体。字体文件属于二进制资源，未在本分支自行加入。

建议集成会话把子集化后的 Noto Sans SC、Manrope 加入工程并在 `Info.plist` 注册，再在 `CarUI` 用统一字体 helper 替换 `.system(size:weight:)` 调用。加入前界面保持系统字体，不影响布局。

## 2. 图片素材

- 车侧图继续使用现有 `R7` 图片集，暂未区分日/夜白车黑车。
- 车辆页俯视车图目前是 SwiftUI 图形占位，智能空调页也没有原厂座舱图；如需与原型一致，请集成会话加入俯视车图（日/夜）和座舱示意图（日/夜）资源，并告知资源名，前端再接 `Image` 与热区定位。

## 3. 接口层配合

- **前风挡除雾**：`CarCommand.frontDefrost` 存在，但 `CloudCommandTable.commandType` 返回 `nil`，真实发送会提示未接入。当前 `SmartClimateView` 只做本地演示开关并提示“云端指令类型待真车确认”，没有写入车辆状态。请确认 `climate.setFrontDefrost` 的官方命令类型与参数后补齐命令表。
- **执行记录**：智慧出行的执行记录弹层仍显示“官方执行记录接口待接入”，只用本机操作记录补充；需要接口层提供官方执行历史后再替换占位。
- **车辆提醒 / 告警**：首页暂未加入原型的低电、胎压、12V 告警入口；如接口层提供告警列表字段，可在 `CarSnapshotMapper` 映射后由前端补入口。
- **真实账号**：账号弹层仍使用 `MockAccountService` 演示登录，真实登录链接入由账号/会话负责。

## 验证

本分支只改了 `ios-spike/CarUI/` 页面与交互，未改 `Car/` 命令表、状态机、无感文件、`project.yml` 版本号和 `docs/24`。本机没有 Swift/Xcode，改动需在集成会话的 macOS 构建或 `feat/**` 分支构建工作流中做编译与真机预览确认。
