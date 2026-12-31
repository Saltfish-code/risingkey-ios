# RisingKey 前端接口约定

这份文档只约定前端页面需要什么数据、发什么动作，以及每个动作应该拿到什么回执。真实登录、易盾、签名、TSP 网关、蓝牙协议、云端指令 `application` 字段都由后端或原生蓝牙层处理，前端页面不直接碰。

原型里的数据全部是前端模拟的。后端接进来时，只需要提供下面这些接口或等价的原生桥接方法，页面的 DOM、状态机和视觉都不用改。

## 0. 通用约定

- 基础路径：假设为 `/api/v1`，具体域名由部署决定。
- 认证：`Authorization: Bearer <accessToken>`，由后端负责刷新；前端只处理 `401 / AUTH_EXPIRED`。
- 编码：UTF-8，JSON；时间用 ISO 8601 字符串，带时区。
- 单位：续航 `km`、温度 `°C`、胎压 `bar`、电量 `%`、里程 `km`、能耗 `kWh/100km`、时长 `min`、电压 `V`。
- 统一响应格式：

```json
{ "ok": true, "data": {}, "error": null }
```

```json
{ "ok": false, "data": null, "error": { "code": "VEHICLE_OFFLINE", "message": "车辆离线", "retryable": true } }
```

前端会按下面这些错误码做提示或回退：

| code | 前端表现 |
| --- | --- |
| `AUTH_EXPIRED` | 清登录态，弹出登录 |
| `VEHICLE_OFFLINE` | 离线条，按钮禁用，给「唤醒」 |
| `BLE_UNAVAILABLE` | 数字钥匙显示未连接，锁车/寻车改走云端或提示失败 |
| `KEY_NOT_ACTIVE` | 无感解锁开关置灰，提示先激活钥匙 |
| `COMMAND_REJECTED` | 指令节点标记未确认，回滚本地临时状态 |
| `COMMAND_TIMEOUT` | 指令超时，给重试，不当作成功 |
| `RATE_LIMITED` | 短信验证码倒计时或稍后再试 |
| `UNKNOWN` | 通用失败提示，保留重试 |

- 指令提交支持 `Idempotency-Key` 请求头，避免重复点击产生多条控车指令。

## 1. 登录与账号

| 方法 | 路径 | 请求 | 返回 | 页面用到的地方 |
| --- | --- | --- | --- | --- |
| POST | `/auth/sms-code` | `{ phone }` | `{ requestId, retryAfterSec }` | 登录弹层「获取验证码」 |
| POST | `/auth/login` | `{ phone, code, requestId? }` | `{ accessToken, refreshToken, expiresIn, user }` | 登录弹层「登录」 |
| POST | `/auth/refresh` | `{ refreshToken }` | 新的 token 对 | 无感刷新，不单独出页面 |
| POST | `/auth/logout` | 空 | `{ ok: true }` | 「我的」退出登录 |
| GET | `/me` | 空 | 见下 | 「我的」头像、手机号、登录设备 |
| GET | `/me/preferences` | 空 | 见下 | 外观、通知、触感；可先存本地 |
| PATCH | `/me/preferences` | 要改的偏好字段 | 更新后的偏好 | 同上 |
| GET | `/vehicles` | 空 | `Vehicle[]` | 确定当前车辆、车型名、VIN 尾号、能力位 |

```json
// GET /me
{
  "id": "u_xxx",
  "name": "R7 车主",
  "maskedPhone": "138****8826",
  "devices": [
    { "id": "dev_1", "name": "iPhone 17", "current": true, "lastActiveAt": "2026-12-28T22:00:00+08:00" }
  ]
}
```

```json
// GET /me/preferences
{
  "theme": "auto",
  "notifications": true,
  "haptics": true,
  "units": { "distance": "km", "temperature": "c", "pressure": "bar" }
}
```

```json
// GET /vehicles
[
  {
    "vin": "LXXXXXXXXXXXXXX26",
    "model": "飞凡 R7",
    "vinTail": "9926",
    "plateMasked": "渝A·•••••",
    "paintColor": "white",
    "role": "owner",
    "bound": true,
    "capabilities": {
      "sunroof": false,
      "sunshade": false,
      "rearSeatHeating": false,
      "rearSeatVent": false,
      "powerTrunk": true,
      "passiveEntry": true
    }
  }
]
```

说明：

- 登录短信、易盾滑块、`quickLogin`、`token swap` 都在后端或登录 SDK 里完成，前端页面只走上面三个 `/auth/*` 接口。如果后续要保留官方网页验证码，再单独加一个内嵌页步骤。
- `capabilities` 决定座椅、车窗、遮阳帘、尾门等控制项是否出现。当前原型按「主副驾加热/通风、无遮阳帘」展示；后排座椅等由这个能力位控制显示。
- 外观、通知、触感可以先存本地；`/me/preferences` 只是可选同步，不接也不影响页面运行。

## 2. 车辆状态

### 2.1 拉取整车快照

`GET /vehicles/{vin}/state`

前端一次拿齐车控页、车辆页需要的所有状态，不分别请求十几个接口。后端内部再去聚合 `getEntireCarInfo`、`getCarStatus`、`getVehicleDetail` 等。

```json
{
  "vehicle": {
    "model": "飞凡 R7",
    "vinTail": "9926",
    "online": true,
    "lastSyncAt": "2026-12-28T22:54:10+08:00",
    "source": "cloud"
  },
  "battery": {
    "soc": 78,
    "rangeKm": 412,
    "charging": false,
    "chargeLimitPct": 90,
    "remainMin": 0,
    "sohPct": 96
  },
  "security": {
    "locked": true,
    "trunkOpen": false,
    "windows": { "fl": 0, "fr": 0, "rl": 0, "rr": 0 }
  },
  "climate": {
    "power": false,
    "targetC": 22.0,
    "cabinC": 24,
    "outsideC": 18,
    "frontDefrost": false,
    "rearDefrost": false,
    "driverHeat": 0,
    "passengerHeat": 0,
    "driverVent": 0,
    "passengerVent": 0,
    "wheelHeat": false
  },
  "tires": {
    "fl": { "bar": 2.4, "tempC": 28 },
    "fr": { "bar": 2.4, "tempC": 29 },
    "rl": { "bar": 2.5, "tempC": 27 },
    "rr": { "bar": 2.5, "tempC": 28 }
  },
  "telemetry": {
    "odometerKm": 18420,
    "consumptionKwhPer100Km": 15.8,
    "voltage12v": 13.2
  },
  "location": {
    "lat": 31.2304,
    "lng": 121.4737,
    "title": "世纪大道",
    "subtitle": "地下车库",
    "parkedLabel": "P2 · B2 层",
    "parkedSince": "2026-12-28T20:38:00+08:00"
  },
  "key": {
    "status": "active",
    "deviceName": "iPhone 17",
    "bleConnected": true,
    "passiveArmed": true,
    "sensitivity": "normal",
    "lastAuthAt": "2026-12-28T22:53:00+08:00",
    "validUntil": "长期有效"
  }
}
```

字段约定：

- `windows.*`：`0` 关闭、`1` 通风、`2` 完全打开。车辆页直接读取该字段展示；车窗弹层可下发 `open`（`2`）。
- `climate.cabinC` / `outsideC`：展示在车辆页「车内温度」和智慧空调页两侧；`climate.targetC` 为智慧空调页温度步进值。
- `climate.frontDefrost` / `rearDefrost`：智慧空调示意图上前风挡 / 后窗两个按钮的状态；`rearDefrost` 对应已核对的 `climate.setRearDefrost`，`frontDefrost` 来自官方示意图，真实指令类型待确认，未确认前后端可先只回显状态。
- `battery.sohPct`、`chargeLimitPct`、`remainMin`：用于车辆页「动力电池 / 健康 96%」「充电中 · 约 32 分钟到 90%」以及首页电量条上的「充电中 · 约 N 分钟」标记；当前不提供修改充电上限或预约充电的指令。
- `telemetry.voltage12v` 用于车辆页「12V 蓄电池」健康项；官方「车辆电机监测」暂无接口数据，页面不展示，等后端提供后替换。
- 智慧空调的「快速降温 / 快速升温」由前端组合电源与目标温度得到；「约 10 分钟后自动关闭」提示来自官方 App，前端不自行计时，后端需按真实车控行为决定是否保留。
- 座椅 `*Heat` / `*Vent`：`0` 关、`1`–`3` 档位；直接对应车况里的座椅档位字段。
- `location` 里没有真实经纬度时允许只返回 `parkedLabel`、`title`、`subtitle`，地图卡片用静态占位；有经纬度时前端再决定接高德/苹果地图。
- `key` 字段允许来自原生蓝牙层，不强制由后端返回；见第 4 节。
- 原型里 `state.vehicle`、`state.battery`、`state.climate` 等字段需要按这张表改名或做一层 adapter，页面本身不需要改。

### 2.2 唤醒车辆

`POST /vehicles/{vin}/wakeup` → `{ "accepted": true }`

页面点「唤醒」后调用；随后每 1–2 秒重拉一次 `/state`，直到 `vehicle.online` 为 `true` 或 30 秒超时。原型里的 1.5 秒唤醒对应这个轮询过程。

### 2.3 同步车况

页面右上角「已同步 · 8 秒前」和下拉刷新都只是重新调用 `GET /vehicles/{vin}/state`。前端用 `lastSyncAt` 计算「多久前」；不另设接口。

### 2.4 行程与统计

`GET /vehicles/{vin}/trips?period=today`

```json
{
  "summary": {
    "distanceKm": 29.6,
    "tripCount": 2,
    "energyKwh": 4.5,
    "consumptionKwhPer100Km": 15.2
  },
  "weekBuckets": [
    { "label": "二", "date": "2026-12-22", "distanceKm": 18.2 },
    { "label": "三", "date": "2026-12-23", "distanceKm": 32.4 },
    { "label": "四", "date": "2026-12-24", "distanceKm": 12.8 },
    { "label": "五", "date": "2026-12-25", "distanceKm": 41.6 },
    { "label": "六", "date": "2026-12-26", "distanceKm": 21.3 },
    { "label": "日", "date": "2026-12-27", "distanceKm": 30.5 },
    { "label": "今", "date": "2026-12-28", "distanceKm": 29.6 }
  ],
  "trips": [
    {
      "id": "t1",
      "dateLabel": "今天",
      "startedAt": "2026-12-28T08:42:00+08:00",
      "endedAt": "2026-12-28T09:14:00+08:00",
      "fromLabel": "家",
      "toLabel": "公司",
      "distanceKm": 18.4,
      "durationMin": 32,
      "energyKwh": 2.7,
      "consumptionKwhPer100Km": 14.7,
      "startSocPct": 84,
      "endSocPct": 78,
      "rangeDeltaKm": 32,
      "regenKwh": 0.6
    }
  ]
}
```

`GET /vehicles/{vin}/trips?period=7d` 返回同一结构，`summary` 换成近 7 天汇总。

`GET /trips/{tripId}` 在列表字段基础上补充：

```json
{
  "avgSpeedKmh": 34.5,
  "maxSpeedKmh": 78,
  "speedSamplesKmh": [18, 36, 52, 68, 72, 40, 22, 48, 60, 31, 14]
}
```

说明：行程明细在飞凡官方接口里没有现成聚合。可以由后端用状态快照定时采样生成并保存，或前端本地存历史再上传；对页面来说只要这三个接口。没有数据时 `trips` 返回空数组、`summary` 全为 0，页面显示空态即可。

## 3. 车控指令

所有远程控制统一走一个入口，前端不需要区分云端 `command_type`。

### 3.1 提交指令

`POST /vehicles/{vin}/commands`，请求头带 `Idempotency-Key`。

```json
{ "type": "climate.setTemperature", "payload": { "targetC": 23.0 }, "preferChannel": "auto" }
```

返回 `202`：

```json
{ "commandId": "cmd_01J...", "channel": "cloud", "status": "pending", "acceptedAt": "2026-12-28T22:55:00+08:00" }
```

`preferChannel` 取 `auto | cloud | ble`。锁车、解锁、后备箱、寻车在蓝牙已连接时后端或原生层可以走 BLE，否则走云端；前端只展示返回的 `channel`，不自己判断。

### 3.2 查询回执

`GET /commands/{commandId}`

```json
{
  "commandId": "cmd_01J...",
  "status": "confirmed",
  "channel": "cloud",
  "label": "空调温度 23.0°C",
  "completedAt": "2026-12-28T22:55:01+08:00",
  "error": null
}
```

- `status`：`pending` 等待回执、`confirmed` 已确认、`failed` 失败、`timeout` 超时。
- 前端在 `pending` 时保留按钮等待态，**不提前把状态写成成功**；`confirmed` 后重拉一次 `/state`；`failed/timeout` 回滚临时值并提示。
- 轮询 300–500ms，最多 15 秒；超时即 `timeout`。如果以后上 SSE/WebSocket，保持同样字段即可，前端可替换轮询。

### 3.3 指令类型

| 前端动作 | `type` | `payload` | 原型里的位置 |
| --- | --- | --- | --- |
| 解锁 | `lock` | `{ "locked": false }` | 首页车锁长按 |
| 上锁 | `lock` | `{ "locked": true }` | 首页车锁单击 |
| 开关空调 | `climate.setPower` | `{ "on": true }` | 智慧空调页电源键 / 首页四列摘要跳转 |
| 调目标温度 | `climate.setTemperature` | `{ "targetC": 23.0 }`，范围 18–32，步进 0.5 | 智慧空调页温度步进 |
| 快速降温 | `climate.setPower` + `climate.setTemperature` | `{ "on": true }` 后 `{ "targetC": 18.0 }` | 智慧空调页「快速降温」；前端组合，无新指令类型 |
| 快速升温 | `climate.setPower` + `climate.setTemperature` | `{ "on": true }` 后 `{ "targetC": 32.0 }` | 智慧空调页「快速升温」；前端组合，无新指令类型 |
| 前风挡除雾 | `climate.setFrontDefrost`（暂定，待真车确认） | `{ "on": true }` | 智慧空调页座舱图顶部按钮；原厂示意图有此项 |
| 后窗除雾 | `climate.setRearDefrost` | `{ "on": true }` | 智慧空调页座舱图底部按钮 |
| 座椅加热 | `seat.setHeat` | `{ "seat": "driver", "level": 2 }`，seat 取 `driver / passenger / rearLeft / rearRight`，level 0–3 | 主副驾加热 |
| 座椅通风 | `seat.setVent` | `{ "seat": "driver", "level": 2 }` | 主副驾通风 |
| 车窗通风 | `windows.set` | `{ "action": "vent", "targets": ["fl","fr","rl","rr"] }` | 车窗弹层「透气」/ 快捷位 |
| 关闭车窗 | `windows.set` | `{ "action": "close", "targets": ["fl","fr","rl","rr"] }` | 车窗弹层「全关」/ 快捷位 |
| 全开车窗 | `windows.set` | `{ "action": "open", "targets": ["fl","fr","rl","rr"] }` | 车窗弹层「全开」 |
| 打开后备箱 | `trunk.open` | `{}` | 首页后备箱 + 长按确认 |
| 开始寻车 | `seek.start` | `{ "durationSec": 3 }` | 首页寻车 / 地图按钮 |
| 停止寻车 | `seek.stop` | `{}` | 寻车中再点一次 |
| 执行备车场景 | 场景作业接口，见第 5 节 |  | 冬日/夏日出行 |
| 关闭备车场景 | 场景作业接口，见第 5 节 |  | 再点一次场景卡 |
| 唤醒 | `POST /wakeup` |  | 离线条「唤醒」 |

### 3.4 前端组合动作

下面这些是前端自己的约束，后端不需要额外接口：

- 解锁、打开后备箱必须长按/按住确认，后端只会在收到请求时执行。
- 车窗弹层固定为「全关 / 透气 / 全开」三选一，点「确定」后一次性下发对应动作。
- 后备箱远程只支持开启，不提供 `trunk.close`。
- 空调温度连续点击时，前端只保留最终值；回执面板聚合为一条记录。
- 寻车持续 3 秒；中途点停止会发 `seek.stop`。
- 智慧空调图上的座椅按钮每次点按按 0→1→2→3→0 循环，对应 `seat.setHeat` / `seat.setVent`；加热与通风互斥，开启一边时前端把另一边关到 0。
- 手动改空调/座椅/除雾时，前端清除已激活的场景状态。
- 首页位置固定在顶栏第二行；充电状态直接显示在电量条那一行（薄荷绿进度条 + 闪电图标 + 剩余分钟）；上次行程显示在电量条下方。三者不共用槽位，后端不需要额外字段。

## 4. 数字钥匙与蓝牙

数字钥匙分两层：后端只管钥匙状态查询，蓝牙连接、认证、RKE、灵敏度由 iOS 原生蓝牙层负责，前端页面通过桥接拿状态。

### 4.1 查询钥匙状态

`GET /vehicles/{vin}/key`

```json
{
  "status": "active",
  "deviceName": "iPhone 17",
  "keyIdMasked": "••••9926",
  "validUntil": "长期有效",
  "lastAuthAt": "2026-12-28T22:53:00+08:00"
}
```

`status`：`active` 有效、`not_activated` 未激活、`expired` 已过期。未激活时页面把无感解锁开关置灰，后续可挂「去激活」流程；激活流程接口先不定义，等做配对页时再补。

### 4.2 原生蓝牙桥接（非 HTTP）

原生层暴露给页面的状态与方法，建议用同一个结构：

```ts
type BleState = "unsupported" | "idle" | "scanning" | "connecting" | "authenticated" | "disconnected";

interface VehicleKeyBridge {
  getState(): {
    bleState: BleState;
    connected: boolean;
    passiveArmed: boolean;
    sensitivity: "conservative" | "normal" | "sensitive";
    lastAuthAt: string | null;
  };
  setPassiveArmed(enabled: boolean): Promise<void>;
  setSensitivity(level: "conservative" | "normal" | "sensitive"): Promise<void>;
  // 本地 RKE：蓝牙已认证时直接发，不经过云端
  rkeLock(): Promise<CommandResult>;
  rkeUnlock(): Promise<CommandResult>;
  rkeOpenTrunk(): Promise<CommandResult>;
  rkeSeek(durationSec: number): Promise<CommandResult>;
  rkeStopSeek(): Promise<CommandResult>;
  onStateChange(cb: (state: VehicleKeyBridge["getState"]): void): () => void;
}
```

`CommandResult` 与 `/commands/{id}` 的返回同形：`{ commandId, status, channel: "ble", error }`。页面拿到后直接走同一套回执逻辑。无感解锁触发后，原生层主动向前端推送最新状态即可，不需要页面轮询。

### 4.3 钥匙偏好的保存

`passiveArmed`、`sensitivity`：原生层为准；如果要多设备同步，后端把这两个字段放进 `GET /vehicles/{vin}/key` 和 `PATCH /vehicles/{vin}/key/preferences`。不接也不影响当前页面。

## 5. 备车场景与预约

原型里「冬日出行」「夏日出行」的立即执行由前端按步骤模拟；预约配置按「智慧出行」页面建模：每个场景有自己的启用开关、包含功能、最多 3 个自定义时间（每条含时间、启用的星期列表、是否启用）。接后端时建议如下。

| 方法 | 路径 | 作用 |
| --- | --- | --- |
| GET | `/vehicles/{vin}/scenes` | 场景列表、组成、当前是否激活、预约配置 |
| POST | `/vehicles/{vin}/scenes/{sceneKey}/execute` | 立即执行一次，返回作业 id |
| POST | `/vehicles/{vin}/scenes/{sceneKey}/close` | 关闭已激活的场景，返回作业 id |
| GET | `/scene-jobs/{jobId}` | 查询作业进度 |
| PUT | `/vehicles/{vin}/scenes/{sceneKey}/appointment` | 保存该场景的预约配置（开关、功能、最多 3 个时间） |
| GET | `/vehicles/{vin}/scene-jobs?limit=12` | 执行记录（预约执行 + 手动执行） |

```json
// GET /vehicles/{vin}/scenes
[
  {
    "sceneKey": "winter",
    "name": "冬日出行",
    "active": false,
    "appointment": {
      "enabled": true,
      "items": { "ac": true, "driverHeat": true, "passengerHeat": true, "rearDefrost": false },
      "times": [
        { "time": "07:30", "days": [1, 2, 3, 4, 5], "active": true },
        { "time": "17:40", "days": [1, 3], "active": true },
        { "time": "21:00", "days": [2, 4, 5], "active": true }
      ]
    },
    "actions": [
      { "type": "climate.setPower", "payload": { "on": true } },
      { "type": "climate.setTemperature", "payload": { "targetC": 26 } },
      { "type": "seat.setHeat", "payload": { "seat": "driver", "level": 2 } },
      { "type": "seat.setHeat", "payload": { "seat": "passenger", "level": 2 } }
    ]
  },
  {
    "sceneKey": "summer",
    "name": "夏日出行",
    "active": false,
    "appointment": {
      "enabled": false,
      "items": { "ac": true, "driverVent": true, "passengerVent": true },
      "times": [
        { "time": "07:30", "days": [1, 2, 3, 4, 5], "active": false },
        { "time": "17:40", "days": [1, 3], "active": false },
        { "time": "21:00", "days": [2, 4, 5], "active": false }
      ]
    },
    "actions": [
      { "type": "climate.setPower", "payload": { "on": true } },
      { "type": "climate.setTemperature", "payload": { "targetC": 22 } },
      { "type": "seat.setVent", "payload": { "seat": "driver", "level": 2 } },
      { "type": "seat.setVent", "payload": { "seat": "passenger", "level": 2 } }
    ]
  }
]
```

```json
// PUT /vehicles/{vin}/scenes/winter/appointment 请求体（与页面详情一一对应）
{
  "enabled": true,
  "items": { "ac": true, "driverHeat": true, "passengerHeat": true, "rearDefrost": false },
  "times": [
    { "time": "07:30", "days": [1, 2, 3, 4, 5], "active": true },
    { "time": "17:40", "days": [1, 3], "active": true },
    { "time": "21:00", "days": [2, 4, 5], "active": true }
  ]
}
```

```json
// POST .../execute 或 .../close 返回
{ "jobId": "job_01J...", "sceneKey": "winter", "status": "running", "currentStep": 0, "totalSteps": 5 }
```

```json
// GET /scene-jobs/{jobId}
{ "jobId": "job_01J...", "sceneKey": "winter", "status": "completed", "currentStep": 5, "totalSteps": 5, "error": null }
```

```json
// GET /vehicles/{vin}/scene-jobs?limit=12
[
  { "jobId": "job_01J...", "sceneKey": "winter", "kind": "schedule", "status": "completed", "plannedAt": "2026-12-29T07:30:00+08:00", "completedAt": "2026-12-29T07:30:18+08:00" }
]
```

字段约定：

- `days` 取 `1–7`（周一至周日），页面按「工作日 / 周末 / 每天 / 周一、周三…」展示；`time` 为 24 小时制 `HH:mm`，页面用双滚轮选到 5 分钟步进，后端存储任意分钟值都合法。
- `times` 最多 3 条；每条 `active` 控制该时间是否参与预约；`appointment.enabled` 是场景卡片右侧电源开关。
- 首页「已预约 N 个」= `enabled && active` 的时间数量之和；首页车模下方小字在没有新操作时显示最近的启用时间；「执行记录」读取 `scene-jobs`。
- 预约到点执行由后端调度；前端只展示 `running → completed / failed`，不自行计时。
- 后端内部可以调用官方场景接口，也可以拆成单条指令顺序执行；对前端来说只认这组接口。
- 页面上的「备车中 2/5」来自 `currentStep / totalSteps`；拿不到分步进度时退化成「执行中」也可以接受。

## 6. 和已知飞凡接口的对应关系

后端实现上面的 BFF 接口时，内部大概率会用到下面这些已经逆出来的路径。它们属于后端/原生层，前端不直接调用；`application` 字段名、场景接口细节需要后端在真车或抓包环境确认。

| 前端接口 / 能力 | 已知飞凡侧接口或通道 | 备注 |
| --- | --- | --- |
| `/auth/sms-code`、`/auth/login` | CAPI `graphicVerificationV2`、`quickLoginByVcodeV3`、`token/swap`；TSP `car/account/smsLogin` | 易盾、设备号、凭证交换都藏在后端 |
| `/vehicles` | `car/api/app/currentVehicle`、`car/api/app/getSimpleVehicleInfo`、`car/api/app/getVehicleDetail` | 多车列表与能力位 |
| `/state` | `car/vehicle/getEntireCarInfo`、`biz/cvl/shadow/getCarStatus` | 需要后端合成一个快照 |
| `/wakeup` | `car/mno/wakeup` | 唤醒后再拉状态 |
| `/commands`、`/commands/{id}` | `POST cvcc/controlDetail/{command_type}` + `GET cvcc/controlDetail/vcResult` | 10 类 `command_type`：`lock`、`acSwitch`、`acTarget`、`acHtdRrWnd`、`seatHeating`、`seatVent`、`window`、`silentUnlck`、`seek`、`sunShade`（这辆车没有遮阳帘） |
| 蓝牙锁 / 后备箱 / 寻车 / 无感解锁 | BLE ICCE（RKE 两段挑战、靠近解锁、远离落锁） | 原生层实现，前端只拿状态与结果 |
| `/key`、钥匙偏好 | `car/btk/queryKey`、`downloadKey`、`whiteBoxInitalize`、`timeSync`、`generate` | 激活/下载流程当前原型没有画，先留状态接口 |
| `/trips` | 无单一现成接口 | 后端采样状态聚合，或本地保存后上传 |
| `/scenes`、`/scene-jobs` | `cti/api/travel/scene/list/v2`、`detail/v2`、`execute`、`close`、`update/v2` | 定时预约对应 `periodList`、`appointmentSwitch`、`startTime` |
| 偏好 | 无 | 本地保存即可 |

## 7. 原型里的模拟入口

前端代码只有 `app.js`，所有模拟都集中在这里。接后端时保持 `updateUI()` 和子渲染函数不动，替换下面这些数据入口即可：

| 位置 | 现在做什么 | 接后端后 |
| --- | --- | --- |
| `makeState(preset)`、`applyPreset()` | 生成 6 组演示状态 | 改为拉 `/state`、`/scenes`、`/trips`，预设条只保留给评审用 |
| `manualSync()`、`wakeUp()` | 模拟 0.7s / 1.5s | 调 `/state`、`/wakeup` 后轮询 |
| `triggerUnlock()`、`triggerLock()`、`confirmOpenTrunk()`、`toggleSeek()` | 定时器延迟后本地改状态 | 调 `/commands` 或原生 RKE，再轮询回执，确认后重拉 `/state` |
| `applyClimate()`、`sendWindows()`、`setLevel()` | 立即改本地值，430ms 后算确认 | 提交指令后保留 `pending`，`confirmed` 才写入正式状态；失败回滚 |
| `runScene()`、`requestToggleTravelScene()`、`saveTimeDraft()` | 每 290ms 推进一步；预约配置存在 `state.appointments` | 调场景作业与 `PUT .../appointment`，按 `currentStep/totalSteps` 更新进度 |
| `submitLogin()`、`logout()`、`sendCode()` | 任意 6 位验证码都通过 | 调 `/auth/sms-code`、`/auth/login`、`/auth/logout` |
| `logs`、`logStart()`、`logDone()` | 本地回执记录 | 直接写接口返回的 `status`、`channel`、`label`，结构不变 |

页面不需要知道 TSP 域名、签名、易盾、`eventId`、蓝牙分片；这些都在后端或原生层收口。
