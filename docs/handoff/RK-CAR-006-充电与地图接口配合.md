# RK-CAR-006 · 充电模块与地图导航接口配合

状态：部分完成（2027-01-01 集成处理：已把 msChargeStatus 映射为 CarSnapshot.Battery.chargeStatusCode/chargeStatusText，新增 chargePowerKw（bs(bmsPackVol*bmsPackCrnt)/1000），ChargingSheet 现已显示官方码表状态（慢充中/快充中/充电完成/已连接未充电/充电已预约等）与充电功率；充电启停/上限/预约充电指令与预约时间字段仍需真车确认；车辆经纬度已由 period.latitude/longitude 映射，刷新快照即更新，逆地理/地图跳转由前端 MapKit 处理。以下为原文。）
位置：`ios-spike/CarUI/ChargingSheet.swift`、`ios-spike/CarUI/CarSheets.swift`（ParkingSheet）
提出：`feat/frontend` 前端优化

## 1. 充电状态、预约充电与充电控制

当前 `ChargingSheet` 只读取 `CarSnapshot.Battery` 已有的 `soc / rangeKm / charging / chargeLimitPct / remainMin / sohPct`，展示充电状态、预约充电和充电控制三个区块。其中预约充电开关/开始时间和充电上限/开始停止按钮是**本地界面演示**，只弹提示，不向车辆发送任何请求。

需要 `ios-spike/Car/` 接口层配合：

- 确认并补齐充电相关字段：充电枪连接状态、充电功率/电压/电流、预计充满时间、是否预约充电、预约开始时间、充电上限等。
- 提供充电启停、设置充电上限、预约充电等云端指令的 `CarCommand`、`CloudCommandTable` 映射与回执解析。
- 在命令表未接入前，请保留当前 UI 的演示提示，不要让前端直接拼未核对的请求。

## 2. 车辆实时位置地图与导航

`ParkingSheet` 已改为 MapKit 地图：有 `location.lat / lng` 时显示车辆标注，并支持「刷新位置」和「导航到车辆」（打开 Apple 地图驾车路线）。真实服务未上报坐标时显示占位提示，不编造位置；Mock 预览用上海演示点并明确标注「演示位置」。

需要接口层配合：

- 确认车辆实时位置字段（经纬度、更新时间、定位来源）在云端快照/轮询中的映射，并保证刷新快照能拿到最新坐标。
- 如需地址名/停放点逆解析，由接口层或后续定位模块补充，前端只展示已有 `title / subtitle / parkedLabel`。

## 验证

本分支只改 `ios-spike/CarUI/`，未改 `ios-spike/Car/`、无感文件、`project.yml` 与 `docs/24`。本机没有 Swift/Xcode，MapKit 与充电弹层需在 macOS 构建或 `feat/**` 分支构建工作流里编译，并在真机/模拟器确认地图标注、Apple 地图跳转和弹层布局。
