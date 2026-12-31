# 04 车辆信息/车况读取与登录/账号/车辆列表接口调研

> 只读调研。分级：A=反编译模型/接口定义或官方 dex 字符串可见；B=iOS 实现/本地文档归纳；C=需真机只读核对。未写入账号/手机号/VIN/设备标识/密钥/个人信息。

## 1. 车况模型字段表（`VehicleStatus`）
证据：`reverse/extra/models/VehicleStatus.java:31-49,327-653`；`TspApiService.getEntireCarInfo` 返回 `BaseResponse<VehicleStatus>`（`reverse/extra/TspApiService.java:62-63`）；官方 dex 含 `getACStatus/getBMSPackSOCDsp`（`.../opencode/official-dex-utf8.txt` grep）。

| 字段（路径） | 可推断含义 | 证据 |
|---|---|---|
| `lock.vehLockingState` | 车锁码。`isLocked()`：2/3/4=锁定，0/1=未锁，其他未知。 | A `VehicleInfoLock.java:19-20`; `VehicleStatus.java:620-629` |
| `door.frontLeftDoorStatus/frontRightDoorStatus/rearLeftDoorOpenStatus/rearRightDoorOpenStatus` | 四门开关码；任一非0计入“有开启”。 | A `VehicleInfoDoor.java:23-26`; `VehicleStatus.java:327-352` |
| `door.trunkOpenStatus/bonnetOpenStatus/chargeCapOpenStatus` | 后备箱/前舱盖/充电口盖开关码。 | A `VehicleInfoDoor.java:20-27` |
| `window.ssdOpenPosSts` | 天窗/遮阳帘位置状态码（`ssd` 缩写，硬件待确认）。 | A `VehicleInfoWindow.java:18` |
| `period.frontLeft/Right/rearLeft/RightWindowPosition` | 四窗位置(Double)。 | A `VehicleInfoPeriod.java:40,42,50,52` |
| `period.frontLeft/Right/rearLeft/RightTirePressure` | 四轮胎压(Long)。`formatTirePressureBar`：`value/100.0` 显示 bar；`<=0` 或 `-100`=未知。 | A `VehicleInfoPeriod.java:39,41,49,51`; `VehicleStatus.java:113-115` |
| `period.fl/fr/rl/rrTireTem` | 四轮胎温(Double)。 | A `VehicleInfoPeriod.java:37-38,53-54` |
| `warning.frontLeft/Right/rearLeft/RightTireStatus` | 四轮胎压/胎温告警码。 | A `VehicleInfoWarning.java:18-21` |
| `period.bmsPackSocDsp/bmsPackSoc` | SOC。`getSocPercent()` 优先 `bmsPackSocDsp`，回退 `bmsPackSoc`，四舍五入取整。 | A `VehicleInfoPeriod.java:25-26`; `VehicleStatus.java:523-534` |
| `period.imcuVehElecRng` | 剩余续航(Double，km 推断)；`getElecRangeKm()` 四舍五入。 | A `VehicleInfoPeriod.java:45`; `VehicleStatus.java:399-406` |
| `hvBattery.bmsChargeStatus` | 充电状态码。`chargeStatusLabel`：1慢充/2完成/3均衡/4异常/5连接中/6充放电枪异常/7已连接未充电/8中止/9已预约/10快充/11放电枪已连接/12混合充电/13放电中/14放电中止/15放电结束/其他“未插枪”。 | A `VehicleInfoHVBattery.java:19`; `VehicleStatus.java:57-101` |
| `period.chargingRemainTime/disChargingRemainTime` | 充电/放电剩余时间(Double，单位未写明)。 | A `VehicleInfoPeriod.java:29,32` |
| `hvBattery.bmsOnboardChargeTargetSoc` / `imcuCharge.imcuChrgTrgtSocDspCmd` | 充电目标 SOC（电池域/IMCU 域两处）。 | A `VehicleInfoHVBattery.java:22`; `VehicleInfoCharge.java:18` |
| `hvBattery.bmsFastPlugOn/bmsSlowPlugOn/bmsChrgSpRsn` | 快/慢充枪连接、充电停止原因码（命名推断）。 | A `VehicleInfoHVBattery.java:20-23` |
| `ac.acStatus/acOnOffDspCmd` | 空调运行/开关码；`isAcRunning()`：`acStatus!=0` 为运行。 | A `VehicleInfoAC.java:24,26`; `VehicleStatus.java:593-598` |
| `ac.acLTemDspCmd/acRTemDspCmd` | 左/右目标温度(Double)。`formatTargetTemp`：<0未知，<=17=LO，>32=HI，否则整数℃。 | A `VehicleInfoAC.java:23,25`; `VehicleStatus.java:104-111` |
| `period.acInCarTemperature/outsideCarTemperature` | 车内/车外温度(Double)；`-1/254/255` 过滤为 null。 | A `VehicleInfoPeriod.java:21,48`; `VehicleStatus.java:416-505` |
| `ac.dfstState` | 前除雾状态码（命名推断）。 | A `VehicleInfoAC.java:27` |
| `ac.htdRrWndState` | 后窗加热码；`isRearDefrostOn()`：`==1` 开启。 | A `VehicleInfoAC.java:29`; `VehicleStatus.java:635-640` |
| `ac.acFrontBlowerSpeed/acAutoStatus/acFilterLife` | 前吹风档位/自动/滤芯寿命（命名推断）。 | A `VehicleInfoAC.java:20-22` |
| `seat.fl/fr/sl/srSeatHeatLvl` + `fl/frSeatVentLvl` | 主/副/后左/后右加热档位；前排通风档位。 | A `VehicleInfoSeat.java:18-23` |
| `steeringWheel.steeringWheelHeatingStatus` | 方向盘加热状态码。 | A `VehicleInfoSteeringWheel.java:18` |
| `period.vehOdo` | 总里程(Double)。`getOdoKm()` <0 过滤，四舍五入 km。 | A `VehicleInfoPeriod.java:55`; `VehicleStatus.java:472-484` |
| `period.battVoltage/bmsPackVol/bmsPackCrnt` | 电压/电流。`getChargePowerKw()`=abs(vol*crnt/1000) kW；12V 口径待核对。 | A `VehicleInfoPeriod.java:23-24,28`; `VehicleStatus.java:358-370` |
| `period.latitude/longitude` | 经纬度(Double)。 | A `VehicleInfoPeriod.java:46-47` |
| `isOnLine/isConnected` | 在线/连接码。`isVehicleOnline()`：`isOnLine==1` 在线，`==0` 离线，否则看 off/onLineTime 后用 `isConnected==1`。 | A `VehicleStatus.java:36,38,641-653` |
| `onLineTime/offLineTime/updateTime/isConnectedUpdateTime` | 在线/离线/更新时间。`getLatestVehicleReportTimeMs()` 取 period/basic/lock/updateTime 最大有效值；<10^10 按秒转毫秒。 | A `VehicleStatus.java:37,40-42,429-466` |
| `basic.shifterPosition/sysPwrMd/fotaStatus/eventTime` | 档位/系统电源模式/FOTA/事件时间（命名推断）。 | A `VehicleInfoBasic.java:19-22` |
| `period.vehSpeed` | 车速(Double，单位未写明)。 | A `VehicleInfoPeriod.java:56` |
| `warning.securityAlarmTriggeredStatus` | 安防告警触发码。 | A `VehicleInfoWarning.java:22` |
| `powertrain.eptReadyStatus/remoteVehStartStatus` | 动力就绪/远程启动码（命名推断）。 | A `VehicleInfoPowertrain.java:18-19` |

补充：`CapiVehicleStatusItem{vin,licensePlate,remainingMileage,soc,totalMileage}` 字符串简版（A `CapiVehicleStatusItem.java:21-25`）；`VehicleDriverState.status`，`isInMotion()=="motion"`（A `VehicleDriverState.java:20,82-84`）。

## 2. 接口表

### 2.1 TSP（A `reverse/extra/TspApiService.java:38-108`）
| 方法 | 路径 | 参数/Body | 响应 | 说明 |
|---|---|---|---|---|
| GET | `car/vehicle/getEntireCarInfo` | Query `vin` | `BaseResponse<VehicleStatus>` | 全量车况主接口(:62-63) |
| GET | `biz/cvl/shadow/getCarStatus` | Query `vin` | `BaseResponse<VehicleDriverState>` | 行车状态(:53-54) |
| POST | `car/api/app/currentVehicle` | 无 | `BaseResponse<List<VehicleInfo>>` | 当前账号车辆(:56-57) |
| POST | `car/api/app/getSimpleVehicleInfo` | `VinRequest{vin}` | `BaseResponse<VehicleInfo>` | 单车简要(:65-66) |
| POST | `car/api/app/getVehicleDetail` | `VinRequest{vin}` | `BaseResponse<VehicleInfo>` | 单车详情(:77-78) |
| POST | `car/account/configCurrentVehicle` | `VinRequest{vin}` | `BaseResponse<I000>` | 设当前车辆(:41-42) |
| POST | `car/mno/wakeup` | `VinRequest{vin}` | `BaseResponse<I000>` | 唤醒(:107-108) |
| POST | `car/account/smsCode` | `AuthCodeReq{phone,bussiness}` | `BaseResponse<I000>` | TSP 短信码(:98-99) |
| POST | `car/account/smsLogin` | `SecurityVerifyReq{phone,smsCode,loginPath,policyCodeList,checked,tenantUid,vin}` | `BaseResponse<LoginInfo>` | TSP 短信登录(:86-87) |
| POST | `car/api/login` | `PasswordLoginRequest{phone,password}` | `BaseResponse<LoginInfo>` | 密码登录(:83-84) |
| POST | `car/account/refreshToken` | `RefreshTokenRequest{refreshToken}` | `BaseResponse<LoginInfo>` | 刷新 token(:95-96) |
| GET | `car/api/encryptKey` | 无 | `BaseResponse<LoginInfo>` | 加密 key(:59-60) |
| POST | `car/btk/whiteBoxInitalize` | `WhiteBoxInitRequest` | `BaseResponse<I000>` | 白盒初始化(:80-81) |
| POST | `car/btk/queryKey` | `QueryKeyRequest` | `BaseResponse<I000>` | 查询钥匙(:92-93) |
| POST | `car/btk/downloadKey` | `DownloadKeyRequest{keyId}` | `BaseResponse<I000>` | 下载钥匙(:44-45) |
| POST | `car/btk/timeSync` | `TimeSyncRequest{keyId,rnd}` | `BaseResponse<TimeSyncResponse>` | 时间同步(:101-102) |
| POST | `car/btk/generate` | Header `vin` + `QueryCalibrationBody` | `BaseResponse<CalibrationGenerateResponse>` | BLE 标定(:50-51) |
| POST | `cvcc/controlDetail/{command_type}` | Path+`CommandRequest{clientId,timestamp,application,needSendMsg}` | `BaseResponse<CommandSubmitResponse{eventId}>` | 控车提交(:89-90) |
| GET | `cvcc/controlDetail/vcResult` | Query `clientId,eventId` | `BaseResponse<CommandResultResponse>` | 控车结果(:74-75) |

### 2.2 CAPI（A `reverse/extra/CapiApiService.java:18-35`）
| 方法 | 路径 | 参数/Body | 响应 | 说明 |
|---|---|---|---|---|
| POST | `app-mp/uais/1.1/graphicVerificationV2` | Header `watch-man-mobile`；Query/Form `brandCode`；Form `data,brandCode,timestamp` | `I001oI` | 图形验证后发短信(:24-27) |
| POST | `app-mp/uais/1.0/quickLoginByVcodeV3` | 同上 | `I001oI` | 短信验证码登录(:29-32) |
| GET | `api/validation/toc/token/swap` | Query `types,deviceId` | `I001oI`(`CapiTokenSwapResult`) | token 交换(:34-35) |
| GET | `app-mp/vowner/1.0/getUserVehiclesV2` | Query `data,brandCode` | `I001oI` | 车辆列表(:18-19) |
| POST | `api/tsp-ba/v1/Vehicle/getVehicleStatus` | `CapiVehicleStatusRequest{vin:List<String>}` | `I001oI` | 简版车况(:21-22) |

### 2.3 iOS 已落地调用（B）
- CAPI：`graphicVerificationV2/quickLoginByVcodeV3/token/swap/getUserVehiclesV2`（`ios-spike/RisingKeyAPI.swift:204-276`）。
- TSP：`encryptKey/whiteBoxInitalize/queryKey/downloadKey/timeSync/generateBleCalibration`（`:280-328`）。
- 头与签名：CAPI/TSP 带 `x-token/x-timestamp/x-nonce/x-appkey/x-sign/path/vin/t-*`；CAPI 另有 roewe 头与可选 `token`（`:96-147,150-197`）；登录表单与短信 payload 见 `LoginPolicy.swift:1-167`。密钥/盐值不复制。

## 3. 值语义不确定项（C，保留多解释）

| 字段 | 可能解释 | 真机只读核对 |
|---|---|---|
| `vehLockingState` | 0/1=未锁、2/3/4=锁定已由代码实现；各码细分语义未知。 | 驻车已锁/未锁各拉一次 `getEntireCarInfo` 对照。 |
| 门/窗/后备箱/前舱/充电口状态码 | 非0视为开启（聚合逻辑）；1开0关或中间态未知。 | 逐项对照实物状态，只读。 |
| `acStatus/acOnOffDspCmd/dfstState/htdRrWndState` | `acStatus!=0` 运行、`htdRrWndState==1` 开已见代码；其余码值未知。 | 空调/后除雾开关前后各拉一次。 |
| `bmsChargeStatus` | 0-15 有中文映射；跨车型是否同码表未证实。 | 仅自然充电/空闲状态观察。 |
| 座椅加热/通风档位 | 0可能为关；最大档/“4=关”控制约定待对齐。 | 对照车机档位与返回值。 |
| 胎压 `*TirePressure` | 代码按 `value/100 bar`；原始单位也可能是 kPa/0.01bar。 | 同时记录原值与车机显示换算。 |
| 胎压/胎温告警 `*TireStatus` | 0正常/非0告警仅猜测。 | 只观察正常样本。 |
| 车内/外温度 | -1/254/255 视无效；℃ 推断未见协议声明。 | 与车机温度对照。 |
| `updateTime/eventTime/onLineTime/offLineTime` | 代码对 <10^10 按秒转毫秒；各字段口径可能不同。 | 同次响应比对数量级与当前时间。 |
| `CapiVehicleStatusItem.soc/remainingMileage/totalMileage` | 字符串；单位%/km 未证实。 | 与 `getEntireCarInfo` 同车同时间比对。 |
| `VehicleDriverState.status` | `motion`=运动中；其他枚举未知。 | 驻车/行驶后（安全场景）只读 `getCarStatus`。 |

## 4. 与 API-CONTRACT 对照
证据：`risingkey-design/API-CONTRACT.md:40-99,106-198,201-253,485-498`。

| 合同接口 | 官方可直接给 | 需聚合/转换 | 官方未直接给 |
|---|---|---|---|
| `/vehicles` | `VehicleInfo`：vin/licensePlate/saleModelName/paintColor/roleName/currentVehicleFlag 等（A `VehicleInfo.java:24-49`）；`getUserVehiclesV2`/`currentVehicle`。 | `vinTail/plateMasked/bound/capabilities` 本地派生。 | 能力位真值（sunroof/sunshade 等）无统一字段。 |
| `/me` | CAPI 登录返回 `CapiLoginUserData{token,userId,mobile,hasVehicle}`（A `CapiLoginUserData.java:20-23`）；`CapiQuickLoginResult`。 | `maskedPhone/name/devices` 需组装。 | 设备列表、偏好同步无现成证据。 |
| `/state` | `getEntireCarInfo` 提供锁/门窗/胎压/SOC/续航/温度/空调/座椅/方向盘/里程/经纬度/在线/时间/基础行车字段；`getCarStatus` 提供 motion；`getVehicleStatus` 提供简版 soc/续航/总里程。 | 合同 `security/windows/climate/tires/telemetry/location/key` 需映射换算；`windows` 0/1/2、`frontDefrost` 待确认。 | `battery.sohPct/chargeLimitPct/remainMin` 口径不全；`location.title/subtitle/parkedLabel` 无接口；`key` 主要来自本地/蓝牙。 |
| `/trips` | 无直接行程接口；仅有 `vehOdo/bmsPackSoc*/eventTime` 可采样（A `VehicleInfoPeriod.java`）。 | summary/weekBuckets/trips 需后端采样聚合。 | 行程明细、能耗、起止点、速度采样、充电会话聚合无现成接口。 |

## 5. 真机只读验证优先级（不下发控制）
1. P0 车辆列表：已登录态调 `getUserVehiclesV2` 或 `currentVehicle/getSimpleVehicleInfo`，确认结构与车辆标识字段。
2. P0 全量车况：驻车在线调 `getEntireCarInfo?vin=`，记录 `isOnLine/isConnected/updateTime/lock/door/bmsPackSocDsp/imcuVehElecRng/vehOdo`。
3. P0 值语义：同一时刻对照车机/官方 App，核对锁、四门窗、胎压单位、SOC、续航、里程。
4. P1 温度空调：空调/后除雾开关前后各拉一次，核对 `acStatus/acOnOffDspCmd/htdRrWndState/dfstState/车内外温度`。
5. P1 充电：仅自然充电状态记录 `bmsChargeStatus/快慢枪/chargingRemainTime/目标SOC`。
6. P2 驾驶状态：驻车与行驶后（安全前提）只读 `getCarStatus`，确认 `status` 枚举。
7. P2 CAPI 简版：`getVehicleStatus` 与 `getEntireCarInfo` 同时拉取比对 soc/续航/总里程。

## 6. 证据索引
- 接口：`reverse/extra/TspApiService.java:38-108`；`reverse/extra/CapiApiService.java:18-35`。
- 模型：everse/extra/models/ 下 VehicleStatus/Period/Basic/AC/Door/Lock/Window/Seat/HVBattery/Powertrain/SteeringWheel/Warning/Charge/Simulation/CapiVehicleStatus* /Command*/CState/ClimatePreset/PeriodVO/VehicleInfo/VehicleDriverState/LoginInfo/AuthCodeReq/SecurityVerifyReq/RefreshTokenRequest/VinRequest/Capi*Login*/TokenSwap*/GetVCode*/BaseResponse 等。
- iOS 现状：`ios-spike/RisingKeyAPI.swift:56-359`；`ios-spike/LoginPolicy.swift:1-167`；`ios-spike/SessionVault.swift:1-51`。
- 本地归纳：`risingkey-ios-batch053/docs/06-其他功能接口与数据模型.md`、`08-官方客户端对照与账号登录链.md`、`09-车况与行程验证.md`。
- 合同：`risingkey-design/API-CONTRACT.md:40-253,485-498`。
- 官方 dex 字符串：`.../opencode/official-dex-utf8.txt`（grep：`getUserVehiclesV2/graphicVerificationV2/quickLoginByVcodeV3/token/swap/acStatus/bmsPackSocDsp`）。

