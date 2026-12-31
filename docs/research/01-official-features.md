# 01 官方飞凡 App 4.3.2 功能盘点（车控 / 车辆信息 / 登录账号）

## 一句话结论
官方 4.3.2 dex（字符串）+ 反编译模型显示：车控主链是 `cvcc/controlDetail/{command_type}`（锁/空调/座椅/车窗/寻车/后备箱/遮阳帘）与 `cti/api/travel/scene/*` 智慧出行；车辆信息由 `getEntireCarInfo/v2` + CAPI/TSP 状态接口聚合；登录走易盾图形校验 + 短信验证码 + token swap。充电启停、放电、后视镜/迎宾、宿营/宠物模式有官方字符串线索，但远程命令字段与部分能力边界未确认。

## 证据（本次）
- 官方 dex：`C:\Users\Admin\AppData\Local\Temp\opencode\official-dex-utf8.txt`；CJK：`...\official-cjk.txt`（行号见表）。
- 反编译：`reverse\extra\CapiApiService.java`、`TspApiService.java`、`models\VehicleCommand.java`、`SceneNew.java`、`PeriodVO.java`、`VehicleInfo*.java`。
- 文档：`risingkey-ios-batch053\docs\06-其他功能接口与数据模型.md`（字段基线）、`07-远程指令字段现状.md`、`08-官方客户端对照与账号登录链.md`、`13-远程指令层状态.md`；设计：`risingkey-design\README.md`、`API-CONTRACT.md`。凡凡 reverse 仅旁证。

## 1. 功能清单（证据等级 A=代码/资源直接见；B=字符串/命名推断；C=文档推测/未知）

| 类别 | 功能 | 官方入口/文案证据 | 接口/command/字段线索 | 等级 | 证据位置 |
|---|---|---|---|---|---|
| 车控 | 锁车/解锁 | “锁车门/解锁/车锁/上锁车门” | `POST cvcc/controlDetail/{command_type}`，`lock`；Lock/Unlock 共用 type，`buildApplication()` 被 VMP 抹空 | A | utf8:1305482-1305483；cjk:5484,5500,6015,6100,6437,6540；`VehicleCommand.java:131-158,570-597`；docs06/07 |
| 车控 | 后备箱开启（静默解锁） | “开后备箱/解锁后备箱/后备箱未关闭” | `silentUnlck`，值 `clamp(1,15)`，displayName“开启后备箱” | A | cjk:6012,6243,6436,7000,10101；utf8:1326398；`VehicleCommand.java:456-515` |
| 车控 | 车窗（全关/开/通风） | “车窗/全部车窗/单个车窗/左前…右后/车窗、天窗未关闭” | `window`；WindowAction `CLOSE=1,OPEN=2,VENT=3`；DTO 线索 `CarWindowRequest/setFrontLeftWindowAction` | A | cjk:5265,5294,5301,5303,5371,5373,5397,5499,6515,7003,10104；`VehicleCommand.java:599-681`；docs07 |
| 车控 | 空调开关 | “空调/空调开关/空调制冷开关/空调制热开关” | `acSwitch`，`turnOn?2:0`；DTO `ACOnOffReq/ACOnOffDspCmd` | A | cjk:5461,6383-6385；utf8:1299363；`VehicleCommand.java:26-76`；docs07 |
| 车控 | 空调目标温度 | 车内温度/空调调温语境 | `acTarget`，`clamp(18,32)`；DTO `ACTempRequest/rmtACTargetTemp` | A | cjk:5496；utf8:1299364；`VehicleCommand.java:78-129`；docs07 |
| 车控 | 后窗除雾/加热 | 命令/字段有，中文标签未单独命中 | `acHtdRrWnd`，`turnOn?1:0`；字段 `htdRrWndState` | A | utf8:1299360；`VehicleCommand.java:161-211`；docs06/07 |
| 车控 | 前挡除雾 | v6 UI 有按钮，标“待确认” | 无官方 command_type/中文专词命中 | C | `README.md:16,88,304`；cjk 搜索“前挡/前风挡除雾”无命中 |
| 车控 | 座椅加热 | “座椅加热/主驾加热开关/副驾加热开关/二排…” | `seatHeating`，level+seats，level=4 关闭；SeatPosition `DRIVER=1,PASSENGER=2,REAR_LEFT=4,REAR_RIGHT=8` | A | cjk:5382,6111,6113,6114,6159；utf8:1324754；`VehicleCommand.java:214-292`；docs07 |
| 车控 | 座椅通风 | “座椅通风/通风开关” | `seatVent`，同 seatHeating 结构 | A | cjk:5386,5510,6533；utf8:1324758；`VehicleCommand.java:295-373` |
| 车控 | 方向盘加热 | v6 列不做 | 状态字段 `steeringWheelHeatingStatus` 存在；无远程命令词命中 | B/C | docs06 `VehicleInfoSteeringWheel`；`README.md:91`；cjk“方向盘”无命中 |
| 车控 | 寻车 | “寻车指令” | `seek`，`start?1:0 + durationSeconds`（默认 30） | A | cjk:6219；`VehicleCommand.java:376-454`；docs06/07 |
| 车控 | 天窗遮阳帘/天窗 | “天窗遮阳帘/天窗行程改变/天窗通风模式回调” | `sunShade`（open?100:0）；天窗开关独立命令未见 | A/B | cjk:5344,6206-6207,7003,10104；utf8:1327306；`VehicleCommand.java:518-568`；docs07 |
| 车控 | 充电开始/停止 | “开始充电/停止充电/直接拔掉充电枪停止充电” | dex 有 `startCharge/stopCharge` 字符串；未见绑定 `cvcc/controlDetail` | B | cjk:6128,6245,7641；utf8:289600-289610,289761-289766；docs06 HVBattery/Charge |
| 车控 | 充电上限/预约充电/充电口开合 | v6 列不做 | 本次官方字符串未见“预约充电/充电上限/充电口” | C | `README.md:91`；cjk 搜索无命中 |
| 车控 | 放电/对外放电 | “放电中/放电中止” | 仅状态文案，无控制命令证据 | B/C | cjk:6961-6962；凡凡 strings 有“外放电/放电枪”旁证 |
| 车控 | 后视镜加热/状态 | “后视镜/后视镜加热/后视镜状态” | 无远程折叠/加热 command_type 证据 | B/C | cjk:5312-5314 |
| 车控 | 迎宾（氛围灯迎宾） | “氛围灯迎宾/迎宾” | 无远程控制证据 | B | cjk:5444,5503；`README.md:91`（不做） |
| 车控 | 宠物/宿营模式 | “宠物模式/宿营模式”及说明 | 场景/模式文案，非 controlDetail 证据 | B | cjk:5253-5254,5357-5358 |
| 车控 | 哨兵/远程摄像头 | v6 列不做；摄像头仅通用权限文案 | 未见哨兵/远程车外摄像头控制证据 | C | `README.md:91`；cjk:1910,2418,5148（通用摄像头） |
| 车辆信息 | 整车状态聚合 | 车况字段覆盖门/窗/锁/胎压/电池/空调/位置 | `GET car/vehicle/getEntireCarInfo/v2?vin=`（官方 dex）；凡凡 `getEntireCarInfo`；响应 `VehicleStatus` | A | utf8:1258370；`TspApiService.java:62-63`；docs06:73-95 |
| 车辆信息 | 车况快照/驾驶状态 | 车辆状态接口多版本 | CAPI `getVehicleStatus`（/api/tsp-ba/v1/Vehicle/getVehicleStatus、/app-mp/vp/1.1/getVehicleStatus）；TSP `biz/cvl/shadow/getCarStatus?vin=` | A | utf8:111811,128459,275932,295363-295365,452641；`CapiApiService.java:21-22`；`TspApiService.java:54-55` |
| 车辆信息 | 车辆列表/详情/当前车 | VIN/车牌/车型/当前车辆 | `app-mp/vowner/1.0/getUserVehiclesV2`；`car/api/app/currentVehicle|getSimpleVehicleInfo|getVehicleDetail`；`car/account/configCurrentVehicle` | A | utf8:191714,236979,432811,659172,682456,195196,195219,195222-195223；`CapiApiService.java:18-19`；`TspApiService.java:41-44,56-58,65-67,77-78` |
| 车辆信息 | 页面/字段 | 车锁/门窗/后备箱/胎压/续航/电量/里程/温度/位置 | docs06 `VehicleStatus` 字段：basic/door/lock/window/ac/hvBattery/imcuCharge/seat/steeringWheel/warning/powertrain/period/simulation | A | docs06:73-95；`models/VehicleInfo*.java`；cjk:811-812,3464,5284,6903,6983,7925,8173 |
| 登录/账号 | 图形验证码（易盾） | “获取验证码/校验失败” | `POST app-mp/uais/1.1/graphicVerificationV2`（watch-man-mobile + data/brandCode/timestamp） | A | `CapiApiService.java:24-27`；utf8:384071,385921；docs08 |
| 登录/账号 | 短信申请/短信登录 | “一键登录/手机号快捷登录/获取验证码” | `POST car/account/smsCode`、`car/account/smsLogin`；CAPI `quickLoginByVcodeV3` | A | `TspApiService.java:86-87,98-99`；`CapiApiService.java:29-32`；utf8:195210,357136-357137,384070；cjk:1307-1309,1359,1389-1391 |
| 登录/账号 | 密码登录 | 无页面文案直证 | `POST car/api/login`（PasswordLoginRequest） | B | `TspApiService.java:83-84` |
| 登录/账号 | token 交换/刷新/密钥 | 登录后凭证链 | `GET api/validation/toc/token/swap?types=&deviceId=`；`POST car/account/refreshToken`；`GET car/api/encryptKey` | A | `CapiApiService.java:34-35`；`TspApiService.java:59-61,95-96`；utf8:357135,357138,664864；docs08 |
| 智慧出行 | 场景列表/详情/执行/关闭/更新 | “夏日出行/冬日出行” | `cti/api/travel/scene/list/v2|detail/v2|execute|close|update/v2`；SceneNew/PeriodVO | A | utf8:1305324-1305338；cjk:6861-6874；`TspApiService.java:38-41,47-49,68-73,104-105`；`SceneNew.java`；`PeriodVO.java` |
| 智慧出行 | 场景状态/历史/继续/停止 | 场景执行历史与状态 | `getSceneExeStatus/getSceneStatus/execute/history(/v2)/execute/query/continue/stop` | A | utf8:1305325-1305336 |
| 数字钥匙/唤醒 | 钥匙与唤醒 | “数字钥匙/蓝牙钥匙/下载蓝牙钥匙” | `car/btk/queryKey/downloadKey/whiteBoxInitalize/timeSync/generate` + 官方 dex 额外 btk 路径（queryCalibration/publicKeyExchange/generateTSK/getCarActivationStatus/queryBleKeyConfig/upload*）；`car/mno/wakeup` | A | cjk:627,825-827,1172-1175；utf8:307360-307371,1303258；`TspApiService.java:44-52,80-82,92-94,101-102,107-108` |

## 2. 车控页逐项核对

| 项目 | 结论 | 证据/备注 |
|---|---|---|
| 锁/解锁 | 有 | 同 `lock` type，区分字段未确认（A） |
| 尾门/后备箱 | 有（开启） | `silentUnlck`；无远程关闭证据（A） |
| 车窗 | 有 | CLOSE/OPEN/VENT（A） |
| 空调 | 有 | acSwitch + acTarget（A） |
| 温度 | 有 | 18-32 clamp，步进真值未确认（A/B） |
| 前/后除雾 | 后窗有；前挡不确定 | acHtdRrWnd 明确；前挡无命令证据（A/C） |
| 座椅加热/通风 | 有 | 档位+座位列表，后排能力按车型（A/B） |
| 方向盘加热 | 状态有，控制未见 | 字段有，命令无（B/C） |
| 充电启停/上限/预约充电/放电 | 启停/放电有线索；上限/预约未见 | start/stopCharge 非 controlDetail 绑定待证（B/C） |
| 寻车 | 有 | seek start+duration（A） |
| 天窗/遮阳帘 | 遮阳帘有；天窗边界不清 | sunShade + 天窗通风回调（A/B） |
| 后视镜 | 存在 | 折叠远程控制未见（B/C） |
| 迎宾灯 | 存在 | 远程控制未见（B） |
| 哨兵 | 未见证据 | C |
| 远程摄像头 | 未确认 | 仅通用摄像头权限（C） |

## 3. 车辆信息页字段与页面
- 页面：车锁/门窗/后备箱、SOC/续航/充电、胎压、空调与车内外温度、座椅状态、位置、里程/电耗（A/B，docs06 + cjk）。
- 字段基线（A，docs06）：`VehicleStatus`=basic/door/lock/window/ac/hvBattery/imcuCharge/seat/steeringWheel/warning/powertrain/period/simulation；关键字段 `vehLockingState`、门窗/尾门、`ssdOpenPosSts`、`acOnOffDspCmd/acLTemDspCmd/htdRrWndState`、座椅档位、`bmsPackSocDsp/bmsChrgSpRsn/bmsOnboardChargeTargetSoc`、胎压胎温、`latitude/longitude/vehOdo/imcuVehElecRng` 等。
- 版本提示：官方见 `getEntireCarInfo/v2`，凡凡模型是基线，不等于 4.3.2 全量字段（A）。

## 4. 登录页流程与接口
1. 易盾/图形校验：`graphicVerificationV2`（A，CapiApiService+docs08）。
2. 申请短信：`smsCode`（TSP）/登录链路配套（A）。
3. 验证码登录：`quickLoginByVcodeV3`（CAPI）或 `smsLogin`（TSP）；`car/api/login` 密码登录存在（A/B）。
4. 凭证：`token/swap`、`refreshToken`、`encryptKey`（A）。
5. 取车：`getUserVehiclesV2` + current/detail/simple/configCurrentVehicle（A）。
6. 现状：docs08/13 记录 22002/签名与 header 差异/真机未闭环，只作风险记录，不算闭环证据。

## 5. 官方有但 v6 缺失/标注不做
- v6 明确不做：充电启停、充电限值、预约充电、哨兵、远程摄像头、迎宾灯、充电口开合、风量/内循环、方向盘加热（`README.md:91`）。
- 官方有线索但 v6 未覆盖：开始/停止充电（B）、放电状态（B）、后视镜加热/状态（B）、氛围灯迎宾（B）、宠物/宿营模式（B）、天窗通风模式/遮阳帘细节（A/B）、场景历史/状态接口（A）。
- v6 有但待确认：前挡除雾命令类型（C）。

## 6. 凡凡有而官方证据未看到
- 凡凡 `VehicleCommand` 给出本地枚举/数值逻辑（SeatPosition/WindowAction/level 编码），但官方 application key 仍被 VMP 抹掉（A，docs07/13）。
- 凡凡 `getEntireCarInfo`（无 v2）与官方 `getEntireCarInfo/v2` 并存，字段版本可能不同（A）。
- 凡凡有密码登录接口；官方页面文案未直证（B）。
- 官方 dex 的 btk 路径比凡凡多（`uploadActivationCondition/uploadK1WriteResult/generateTSK/queryBleKeyConfig/getCarActivationStatus` 等）（A）。

## 7. 未确认项与真机验证方法（不执行）

| 未确认项 | 原因 | 建议方法（仅方法） |
|---|---|---|
| controlDetail `application` key | VMP 抹空 | 授权测试机 Frida hook `buildApplication()`/发送点，导出脱敏 JSON |
| lock/unlock 区分字段 | 同 type、body 空 | 对比锁/解锁两次脱敏抓包或 hook |
| 前挡除雾命令 | 无命令证据 | 官方 App 触发前挡除雾抓包，核对回读字段 |
| start/stopCharge 是否远程控车 | 仅字符串 | 点击充电启停抓包看路径/body |
| 充电上限/预约/充电口/放电控制 | 无命令证据 | 在官方充电页逐项操作抓包；无入口记“无” |
| 天窗开关 vs 遮阳帘 | sunShade 已见，天窗开关未见 | 按车型配置在官方 App 操作并抓包 |
| 后视镜折叠/迎宾/方向盘加热/哨兵/远程摄像头 | 证据弱或无 | 按官方入口逐项核对；无入口不猜接口 |
| getEntireCarInfo v2 字段差异 | 版本并存 | 测试账号拉 v2 脱敏响应对照 docs06 |
| 登录 22002/短信链路 | docs08 未闭环 | 按 docs08 回归，记录步骤与 HTTP code/脱敏字段名，不记录验证码凭证 |
