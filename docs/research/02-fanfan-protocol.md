# 02 凡凡 v1.3.5 云端远程车控协议（静态线索）

范围：仅基于本机已有反编译/字符串/文档整理；不含账号、手机号、VIN、设备标识、密钥。
证据等级：A=反编译代码/模型字段直接可见；B=官方或凡凡 APK 字符串/资源名出现；C=按命名风格或现有文档推断的候选，未见直接绑定。

## 0. 已确认的协议骨架（A）

- 提交：`POST cvcc/controlDetail/{command_type}`，Body=`CommandRequest{application: JsonObject, clientId: String, needSendMsg: int, timestamp: long}`。`TspApiService.postVehicleCommand(...)`（`reverse\extra\TspApiService.java:89-90`，`risingkey-ios-batch053\reverse\TspApiService.java:89-90`）；`CommandRequest`（`reverse\extra\models\CommandRequest.java:20-24,140-147`）。
- 提交返回：`CommandSubmitResponse{eventId}`（`CommandSubmitResponse.java:19,93-95`）。
- 轮询：`GET cvcc/controlDetail/vcResult?clientId=&eventId=`，返回 `CommandResultResponse{application, channelId, clientId, eventId, status: CommandState, unionStates}`（`TspApiService.java:74-75`；`CommandResultResponse.java:25-30,233-240`）。
- 状态对象：`CommandState{constraint, controlResult, identify, identifyCode, isOnline, sim}`，`CState{state: Integer, message, extendMessage}`（`CommandState.java:19-24,205-212`；`CState.java:20-22,146-150`）。
- 关键缺口（A）：凡凡/同款加固模型里各 `VehicleCommand.buildApplication()` 只创建 `LinkedHashMap` 并计算数值，未把 key 写入 map（VMP/反编译空壳），所以 `application` 的真实 key 名未被静态确认（`VehicleCommand.java:43-48,97-101,141-145,178-183,240-251,320-332,397-404,473-478,535-540,580-584,619-624`；同结论见 `docs/06-其他功能接口与数据模型.md:183-187`）。

## 1. 凡凡车控/车况/场景功能清单

| 功能 | 通道 | 类/方法/字段 | 证据 |
|---|---|---|---|
| 开/关空调 | 云端 | `VehicleCommand.AcSwitch`，`commandType="acSwitch"`，display 开启/关闭空调，值 `turnOn?2:0` | A `VehicleCommand.java:26-48` |
| 设空调温度 | 云端 | `VehicleCommand.AcTargetTemp`，`"acTarget"`，温度 clamp 18~32 | A `VehicleCommand.java:79-101` |
| 锁车 | 云端 | `VehicleCommand.Lock`，`"lock"`，"锁车" | A `VehicleCommand.java:132-146` |
| 解锁 | 云端 | `VehicleCommand.Unlock`，`"lock"`，"解锁"（与锁车同路径，靠 application 区分） | A `VehicleCommand.java:571-585` |
| 后窗加热 | 云端 | `VehicleCommand.RearWindowHeat`，`"acHtdRrWnd"`，值 `1/0` | A `VehicleCommand.java:161-183` |
| 座椅加热 | 云端 | `VehicleCommand.SeatHeating`，`"seatHeating"`，level(4=关闭) + seats 位掩码 | A `VehicleCommand.java:214-251`; `SeatPosition.java:9-12` |
| 座椅通风 | 云端 | `VehicleCommand.SeatVent`，`"seatVent"`，level(4=关闭) + seats 位掩码 | A `VehicleCommand.java:295-332`; `SeatPosition.java:9-12` |
| 寻车(闪灯鸣笛)/停止 | 云端 | `VehicleCommand.Seek`，`"seek"`，start 默认 true，durationSeconds 默认 30 | A `VehicleCommand.java:376-454` |
| 静默解锁后备箱 | 云端 | `VehicleCommand.SilentUnlockTrunk`，`"silentUnlck"`，value clamp 1~15 默认 15 | A `VehicleCommand.java:457-515` |
| 遮阳帘开/关 | 云端 | `VehicleCommand.SunShade`，`"sunShade"`，值 `100/0` | A `VehicleCommand.java:518-540` |
| 车窗开/关/通风 | 云端 | `VehicleCommand.Window`，`"window"`，`WindowAction{CLOSE=1,OPEN=2,VENT=3}` | A `VehicleCommand.java:600-681` |
| 远程唤醒车辆 | 云端 | `TspApiService.wakeupVehicle` `POST car/mno/wakeup` body `VinRequest` | A `TspApiService.java:107-108`; B 字符串 `car/mno/wakeup`（fanfan-strings:29043） |
| 整车状态 | 云端 | `getEntireCarInfo` `GET car/vehicle/getEntireCarInfo?vin=` -> `VehicleStatus` | A `TspApiService.java:62-63`; B `car/vehicle/getEntireCarInfo`（fanfan-strings:29044） |
| 驾驶员/影子状态 | 云端 | `getCarStatus` `GET biz/cvl/shadow/getCarStatus?vin=` -> `VehicleDriverState` | A `TspApiService.java:53-54`; B（fanfan-strings:28541） |
| 智能出行场景 | 云端 | `getSmartTravelSceneList/detail(v2)`、`execute`、`close`、`update(v2)`，模型 `SceneActionRequest/SceneNew/SceneListItem...` | A `TspApiService.java:38-49,68-72,104-105`; `docs/06:38-49,120-128` |
| 车辆列表/当前车 | 云端 | `getCurrentVehicles/getSimpleVehicleInfo/getVehicleDetail/configCurrentVehicle` | A `TspApiService.java:41-42,56-57,65-66,77-78` |
| BLE RKE 锁/解锁/后备箱/寻车 | BLE(UAES SDK) | `CommandCenter.createRemoteVehicleControlCmd` 支持 `CAR_DOOR_LOCK/UNLOCK/CAR_TRUNK_LOCK/UNLOCK/CAR_SEARCH`；`createRkeRndCmd` 为 RKE 挑战步骤 | A `reverse\CommandCenter.java:458-549`; `ControlCmdType.java:20-28` |
| BLE 车辆信息查询 | BLE | `CommandCenter.createCarInfoCmd` 支持 `CAR_LOCK_STATUS/CAR_ENGINE_STATUS/CAR_WINDOW_STATUS/CAR_LAST_CMD_STATUS` | A `CommandCenter.java:154-207`; `ControlCmdType.java:22-28` |
| BLE 连接/状态/数字钥匙 | BLE | `BlueManager`、`DigitalKeySDK/Service`、`BleAuthManager`、`StatusCenter`、`VehiclePresenceMonitor` 等（无感/认证/状态，不是云端 cvcc） | A 文件存在：`reverse\BlueManager.java`,`DigitalKeySDK.java`,`DigitalKeyService.java`,`BleAuthManager.java`,`StatusCenter.java`,`VehiclePresenceMonitor.java` |

## 2. command_type / application 候选

| command_type(代码) | 数值/结构(已知) | application key 候选 | 置信度/证据 | 备注 |
|---|---|---|---|---|
| `acSwitch` | `turnOn?2:0` | `rmtACSwitchState` | B：凡凡+官方 dex 字符串都有（fanfan-strings:40393；official:212793） | “rmt*” 命名更像远程控制请求字段；字段绑定到该 command_type 未静态证实。 |
| `acSwitch` | 同上 | `ACOnOffDspCmd` / `acOnOffDspCmd` | B：字段名在凡凡/官方字符串与状态模型语境出现（fanfan:2166,4227,34683,79758；official:1259627,1308444）；C：作为 command key 的变体 | `ACOnOffDspCmd` 同时是 `VehicleInfoAC` 状态字段（docs/06:81），命令 key 可能同名或同义不同壳。 |
| `acTarget` | `clamp(temperature,18,32)` | `rmtACTargetTemp` | B：凡凡+官方都有（fanfan:40394；official:212794） | 最接近“远程空调目标温度”语义。 |
| `acTarget` | 同上 | `acLTemDspCmd` / `acRTemDspCmd` | C：状态字段名存在（fanfan strings 4226/4228 附近 AC 字段簇；docs/06:81） | 可能是左右温度显示字段，不一定是远程下发 key。 |
| `lock` (Lock) | 同一路径；Lock/Unlock 代码未暴露 value | `vehLockSwitchState` | B：凡凡+官方都有（fanfan:43424；official:217727） | lock/unlock 的具体值/方向未见；需实测确认 0/1/2 语义。 |
| `lock` (Unlock) | 同上 | `vehLockSwitchState`（同 key 不同值）或 `lock`/`unlock` 布尔 | C：由同 command_type 推断 | A 仅证明同 path，不证明 key。 |
| `acHtdRrWnd` | `turnOn?1:0` | `htdRrWndState` | B：凡凡+官方都有（fanfan:2166,34683；official:200184）；也是状态字段（docs/06:81） | 命令 key 是否同状态字段名待实测。 |
| `seatHeating` | `level`(4=关闭) + `seats` id 列表(1/2/4/8) | `level` + `seats`/`seatIds`/`seatHeatingTypes` | C：`level/seats` 仅见代码字段名；`seatHeatingLevel/seatHeatingTypes` 见字符串（fanfan:40618-40619；official:214128-214129） | buildApplication 计算了 level 和 seat id 数组但未落 key（A）。真实 key 可能是座椅位独立字段（见下一行）。 |
| `seatHeating` | 同上 | `DriverSeatHeatReq`/`PassengerSeatHeatReq`/`RearLeftSeatHeatReq`/`RearRightSeatHeatReq` | B：官方 dex 有 `DriverSeatHeatReq`（official:1051413）；C：其余座位按同构命名扩展 | fanfan 字符串未直接命中这些 Req 名；可能仅官方/服务端命名。 |
| `seatVent` | `level`(4=关闭) + seats | `DriverSeatVentReq`/`PassengerSeatVentReq`/... 或 `seatVentLevel/seatVentTypes` | B/C：官方有 `fun_seatVentControl/seatVentLevel/seatVentTypes`（official:198133,214137-214140）；Req 变体为命名外推 | 同座椅加热，key 形态不确定。 |
| `seek` | `start?1:0`，`durationSeconds` 默认 30 | `durationSeconds` | B：凡凡字符串存在（fanfan:30746）；A：代码字段名 `durationSeconds`（VehicleCommand.java:378,429） | key 名可能与字段同名。 |
| `seek` | 同上 | `start` / `seekStart` / `startFlag` | C：文档候选（docs/05:76）；`startFlag` 在官方出现但上下文是通用 UI/代码词（official:1226622，非车控证据） | 低置信度，需实测。 |
| `silentUnlck` | `clamp(value,1,15)` 默认 15 | `ldspcSilentUnlckReq` | B：凡凡+官方都有（fanfan:36625；official:202250） | 语义与“后备箱静默解锁请求”一致，较强候选。 |
| `sunShade` | `open?100:0` | `rmtSsdCtrlReq` | B：凡凡+官方都有，且有 `_open/_close` 资源名（fanfan:40395,95972-95973；official:212795-212797） | 强候选。 |
| `sunShade` | 同上 | `sunshadeOpen` | C：`docs/13` 暂定名；代码字段叫 `open` 但无 application key 证据 | 备选。 |
| `sunShade` | 同上 | `setSunshadeWindowAction` | B：官方 dex 有（official:1080442） | 官方命名风格，凡凡未命中。 |
| `window` | `WindowAction.value`：CLOSE=1,OPEN=2,VENT=3 | `vehWindowSwitchState` | B：凡凡+官方都有（fanfan:43428；official:217728） | 车窗状态字段同名；命令 key 未证实。 |
| `window` | 同上 | `setFrontLeftWindowAction`/`setFrontRightWindowAction`/`setBackLeftWindowAction`/`setBackRightWindowAction` | B：官方 dex 有（official:1080035-1080036,1080184-1080185） | 单窗粒度命名；凡凡未命中；与当前 WindowAction(单值)模型不完全对应。 |
| `window` | 同上 | `windowAction` | C：`docs/13` 暂定名 | 备选。 |

## 3. 结果码 / 状态码（尽力查找）

| 字段 | 已知事实 | 含义 | 证据 |
|---|---|---|---|
| `CommandResultResponse.status` | `CommandState` 对象 | 容器，无直接枚举 | A `CommandResultResponse.java:29` |
| `CommandState.controlResult` | `CState{state,message,extendMessage}` | 具体 state 数值含义未知，需真机探测时记录 | A 模型只定义结构（`CState.java:20-22`）；未在 com.risingkey 业务代码找到对 `getControlResult().getState()` 的数值判断（仓库内搜索仅模型 getter） |
| `CommandState.isOnline` | `CState` | 在线/离线判定的 state 数值未知，需真机探测时记录 | A 同上 |
| `CommandState.constraint` / `sim` | `CState` | 约束/SIM 状态数值未知，需真机探测时记录 | A 同上 |
| `CommandState.identifyCode` | `Integer` | 业务识别码含义未知，需真机探测时记录 | A `CommandState.java:22,141-143`；无映射表 |
| `CommandState.identify` | `String` | 标识字符串，含义未知 | A |
| `CommandResultResponse.unionStates` | `List<Integer>` | 联合状态码列表，含义未知，需真机探测时记录 | A `CommandResultResponse.java:30` |
| 通用 UI 文案 | "指令执行成功/指令提交失败/指令提交成功但未返回 eventId" | 仅提示语，不是 controlResult.state 映射 | B fanfan strings:44562-44564；A `CommandExecutionState.java:207` 默认消息“指令执行成功” |

结论：本次静态材料**没有**找到 `controlResult.state/identifyCode/isOnline.state` 的数值枚举或比较逻辑；只能确认字段存在与外层结构。实测时必须原样记录整包 `status` 与 `unionStates`。

## 4. 凡凡 APK 字符串新增线索（车控/场景/车况）

路径/接口（B，fanfan-strings 行号）：
- 远程车控：`cvcc/controlDetail/{command_type}`(30162)、`cvcc/controlDetail/vcResult`(30161)。
- 车况：`car/vehicle/getEntireCarInfo`(29044,51192)、`biz/cvl/shadow/getCarStatus`(28541)、`car/mno/wakeup`(29043)。
- 智能场景 v2（代码已用）：`cti/api/travel/scene/list/v2`(30109)、`detail/v2`(30107)、`execute`(30108)、`close`(30106)、`update/v2`(30110)。
- 智能场景其他版本/能力（代码未见调用，疑历史/服务端能力）：`cti/api/travel/scene/list`(76772)、`detail`(76766)、`continue`(76765)、`stop`(76773)、`update`(76774)、`execute/history`(76767)、`execute/history/v2`(76768)、`execute/query`(76769)、`getSceneExeStatus`(76770)、`getSceneStatus`(76771)。

字段/命名线索（B）：
- 远程控制风格字段：`rmtACSwitchState`(40393)、`rmtACTargetTemp`(40394)、`rmtSsdCtrlReq`(40395，且有 open/close 资源 95972-95973)、`ldspcSilentUnlckReq`(36625)、`vehLockSwitchState`(43424)、`vehWindowSwitchState`(43428)。
- 状态/模型字段同名：`ACOnOffDspCmd`(4227)、`htdRrWndState`(2166/34683)、`durationSeconds`(30746)、`seatHeating/seatHeatingLevel/seatHeatingTypes`(40617-40619)、`seatVent/seatVentLevel/seatVentTypes`(40620-40622)。
- 官方 dex 额外命中但凡凡未命中：`DriverSeatHeatReq`(1051413)、`setBackLeftWindowAction`(1080035)、`setBackRightWindowAction`(1080036)、`setFrontLeftWindowAction`(1080184)、`setFrontRightWindowAction`(1080185)、`setSunshadeWindowAction`(1080442)、`startFlag`(1226622，通用上下文，弱)。

## 5. 真机探测建议（最小风险、最能区分字段）

前提：本人车辆旁、安全停车、带实体钥匙；每轮只改一个变量；固定记录 `command_type | application JSON | HTTP | eventId | vcResult.status(controlResult/isOnline/constraint/sim/identifyCode/unionStates) | getEntireCarInfo 对应字段变化 | 车辆实际动作`。先确认 CAPI/TSP 签名与登录态可用（复用 `RisingKeyAPI.swift` 现有头签名）。

1. **seek（最低风险，可逆）**：先发 `seek` start+短时长（如 5s）。候选 key 组合按优先级：`{"start":1,"durationSeconds":5}` → `{"seekStart":1,"seekTime":5}` → `{"startFlag":1,"durationSeconds":5}`。成功判定：提交有 `eventId`；`vcResult.controlResult.state` 收敛为稳定值且 message 无明显拒绝；车辆闪灯/鸣笛；随后可发 stop（start=0）确认可控。若只 HTTP 成功但无动作/无结果收敛，记为“接口接受但字段未命中”。
2. **acSwitch（可见、可回滚）**：先关后开或先开后关（按当前状态反向一次）。候选：`{"rmtACSwitchState":2/0}` → `{"ACOnOffDspCmd":2/0}` → `{"acOnOffDspCmd":2/0}`。成功判定：`vcResult` 成功 + `getEntireCarInfo` 中 AC 相关字段（`acOnOffDspCmd/acStatus`）变化 + 车内空调状态变化。
3. **acTarget（低风险）**：在空调开启后设温度（如 24）。候选：`{"rmtACTargetTemp":24}`。成功判定：`vcResult` 成功 + 车况温度目标字段变化（`acLTemDspCmd/acRTemDspCmd` 相关）+ 车机显示温度变化。
4. **acHtdRrWnd（低风险）**：候选：`{"htdRrWndState":1/0}`。成功判定：`vcResult` + 车况 `htdRrWndState` 变化。
5. **sunShade（有硬件才测）**：先确认配置支持（无则跳过，见 `zone_carcontrol_sunshade_disable`）。候选：`{"rmtSsdCtrlReq":100/0}` → `{"sunshadeOpen":true/false}`。成功判定：`vcResult` + 车况/实物遮阳帘动作。
6. **window（中风险，注意天气/安全）**：先通风(3)再关闭(1)。候选：`{"vehWindowSwitchState":3}` → 单窗 action key（官方命名）组合。成功判定：`vcResult` + `VehicleInfoWindow`/period 窗位置字段变化 + 实际动作。
7. **silentUnlck（中风险，人在车旁）**：候选：`{"ldspcSilentUnlckReq":15}`。成功判定：`vcResult` + 后备箱解锁动作；立即人工确认可关闭。
8. **seatHeating/seatVent（低风险但 key 不确定）**：先单座主驾 1 档，再关(4)。候选优先 `DriverSeatHeatReq` 风格（按官方命名）与 `level/seats` 风格两套，小步试。成功判定：`vcResult` + `VehicleInfoSeat` 对应档位变化。
9. **lock/unlock（最后测，风险最高）**：仅在确认前面命名风格后进行；先解锁再锁或按现场安全决定。候选：`{"vehLockSwitchState":?}`（值需实测区分）。成功判定：`vcResult` + `VehicleInfoLock.vehLockingState` 变化 + 车锁动作；失败/超时不重试、不盲发。

判定原则：HTTP 200/业务成功且有 `eventId` 只代表“提交受理”；以 `vcResult.status` 收敛 + 车况字段变化/实物动作为准；`isOnline` 非在线或 `controlResult` 明确失败时停止该命令重试，先记录完整响应。