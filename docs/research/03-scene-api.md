# 03 场景（智慧出行）API 调研

范围：只做静态证据归纳（A/B），不含真机抓包。工作区：`C:\Users\Admin\risingkey-ios-carkey`（只读证据源）；输出本文件。

## 证据源（A = 反编译源码，B = APK 字符串/现有文档）
- A1 `reverse/extra/TspApiService.java`（场景接口注解）
- A2 `reverse/extra/models/SceneNew.java` / `SceneFunctionNew.java` / `SceneParamNew.java` / `PeriodVO.java`
- A3 `reverse/extra/models/SceneListItem.java` / `SceneListResponse.java` / `SceneActionRequest.java` / `SmartTravelSceneUi.java` / `CState.java`
- B1 `C:\Users\Admin\risingkey-ios-batch053\docs\06-其他功能接口与数据模型.md`（第 5 节，字段/接口摘录）
- B2 `C:\Users\Admin\risingkey-design\API-CONTRACT.md` 第 5 节（前端预约模型）
- B3 `C:\Users\Admin\AppData\Local\Temp\opencode\fanfan-strings.txt`（凡凡 APK 字符串，含完整 scene JSON 示例）
- B4 `C:\Users\Admin\AppData\Local\Temp\opencode\official-dex-utf8.txt`（官方 APK dex 字符串，含 scene 字段/路径）
- B5 `C:\Users\Admin\AppData\Local\Temp\opencode\official-cjk.txt`（官方 APK 中文字符串，含“预约/执行中/停止...”）

> 说明：任务提到的 `official-dex-utf8.txt` 1252887 行附近 periodList 示例，本次复核时因会话重启未重读到该行；但 B3 第 46641-46642 行已有完整可读 JSON 示例，且 B4 含同名字段/路径，可交叉印证（C：位置待真机/再检索确认）。

## 1. 模型逐字段

### 1.1 `SceneNew`（A2，`reverse/extra/models/SceneNew.java`）
| 字段 | 类型 | 默认值 | 含义/证据 |
|---|---|---:|---|
| `sceneId` | `long` | `0L` | 场景 ID。构造器默认 0；`write$Self` 在非默认或显式编码时写入（A2:49-123）。 |
| `sceneName` | `String` | `""` | 场景名称，如“冬日出行/夏日出行”。默认空串（A2:55,127）。 |
| `executeDuration` | `Integer?` | `null` | 执行时长（分钟语义由 B3 示例推断）。默认 null；可空（A2:57,131-133）。B3 JSON：`"executeDuration":10`，且 `duration` 参数 `unit":"min"`。 |
| `functionArray` | `List<SceneFunctionNew>` | `[]` (`D8`) | 场景功能列表。默认空列表（A2:61,136-140）。 |
| `periodList` | `List<PeriodVO>` | `[]` (`D8`) | 预约时段列表。默认空列表（A2:61,142-146）。 |

`SmartTravelSceneUi`（A3）把 `summary(SceneListItem)` + `detail(SceneNew?)` 组合：`getSceneId/getSceneName` 优先 detail；`getEnabledPeriodCount()` 优先 detail.periodList 中 `isEnabled()` 的条数，否则回退 summary.periodCount（A3:SmartTravelSceneUi.java）。

### 1.2 `SceneFunctionNew`（A2）
| 字段 | 类型 | 默认值 | 含义/证据 |
|---|---|---:|---|
| `userSceneFunctionId` | `Long?` | `null` | 用户场景功能实例 ID（服务端侧实例）。B3 示例 `187/188`。 |
| `functionId` | `long` | `0L` | 功能定义 ID。B3 示例 `130/131`。 |
| `functionCode` | `String` | `""` | 功能代码，业务键。B3 示例：`duration`、`T11Hhuanqi`。 |
| `functionName` | `String` | `""` | 功能显示名。B3 示例：“时长”“换气模式”。 |
| `openStatus` | `int` | `0` | 功能开关。B3 示例 `1`=开启；默认 0（A2）。 |
| `paramArray` | `List<SceneParamNew>` | `[]` | 功能参数列表（A2）。 |

### 1.3 `SceneParamNew`（A2）
| 字段 | 类型 | 默认值 | 含义/证据 |
|---|---|---:|---|
| `paramId` | `long` | `0L` | 参数 ID。B3：77/78。 |
| `paramCode` | `String` | `""` | 参数代码。B3：`duration`、`T11H_ACStatus`。 |
| `name` | `String` | `""` | 参数名。B3：“执行时长”“换气模式开关”。 |
| `paramType` | `String` | `""` | 类型。B3：`number` / `enum`。 |
| `paramVal` | `String` | `""` | 当前值（字符串）。B3：`"10"`、`"1"`。 |
| `paramValRange` | `String?` | `null` | 取值范围。B3：`"1～10"`；enum 为 JSON 数组字符串 `[{"key":"换气模式","value":"1"}]`。模型内置 `enumOptions()`/`numericRange()` 解析器（A2）。 |
| `unit` | `String?` | `null` | 单位。B3：`"min"`。 |
| `remark` | `String?` | `null` | 备注。B3 空串。 |

### 1.4 `PeriodVO`（A2，重点）
| 字段 | 类型 | 默认值 | 含义/证据 |
|---|---|---:|---|
| `appointmentSwitch` | `int` | `1` | 预约开关。默认 1；`isEnabled()` 仅当 `==1`（A2:write$Self 默认跳过 1；`isEnabled()`）。B3 示例均为 1。 |
| `travelHour` | `int` | `8` | 预约小时（0-23 语义由 `formattedTime()` clamp 体现）。默认 8（A2）。 |
| `travelMinutes` | `int` | `0` | 预约分钟（0-59）。默认 0（A2）。 |
| `travelPeriod` | `List<Integer>?` | `null` | 重复日列表。B3：`[1,2,3,4,5,6,7]` / `[1,7]` / `null`。 |

`PeriodVO` 内置推导（A2）：`formattedTime()` -> `HH:mm`；`formattedRepeat()`：空/null -> “仅一次”；`[1..7]` -> “每天”；`[1..5]` -> “工作日（周一至周五）”；`[6,7]` -> “周末（周六和周日）”；否则映射 1=周一...7=周日。**C（推断）**：`travelPeriod` 采用 1-7=周一到周日；`null/空` 表示仅一次（由代码字面推断，未见服务端文档）。

### 1.5 `SceneListItem`（A3）
| 字段 | 类型 | 默认值 | 含义/证据 |
|---|---|---:|---|
| `sceneId` | `long` | `0L` | 场景 ID。 |
| `sceneCode` | `String` | `""` | 场景代码（B1 列出；B4 有 `sceneCode` 字段）。 |
| `sceneName` | `String` | `""` | 名称。 |
| `appointmentSwitch` | `I00I010l?` (JSON 原始值) | `null` | 预约开关，类型宽松（数字/字符串都可能）。`isAppointmentOn()` 兼容 1 / "1" / "true" / "on"（A3）。 |
| `periodCount` | `Integer?` | `null` | 预约时段数量。`SmartTravelSceneUi` 回退用它（A3/B1）。 |
| `status` | `Integer?` | `null` | 场景状态。`isExecuting()` 认为 `status==1 || status==2` 为执行中（A3）。 |
| `executeDuration` | `Integer?` | `null` | 执行时长（B1）。 |
| `startTime` | `Long?` | `null` | 开始时间（B1，单位未标注；C 待确认，可能 epoch ms）。 |

### 1.6 `SceneListResponse`（A3）
| 字段 | 类型 | 默认值 | 含义 |
|---|---|---:|---|
| `list` | `List<SceneListItem>` | `[]` | 场景列表。 |

但注意：`TspApiService.getSmartTravelSceneList` 返回 `BaseResponse<I000>`（A1），不是 `BaseResponse<SceneListResponse>`；B1 也标注“响应结构未完全确认”。**C：实际 data 可能是对象包 list，也可能直接数组，需真机确认。**

### 1.7 `SceneActionRequest`（A3）
| 字段 | 类型 | 默认值 | 含义 |
|---|---|---:|---|
| `sceneId` | `long` | 无（必填） | 目标场景 ID。 |
| `vin` | `String` | 无（必填） | 车辆 VIN。 |

## 2. 场景相关接口

### 2.1 TspApiService 已确认（A1，最高可信）
| 方法/路径 | Java 方法 | 参数 | 请求体/响应 |
|---|---|---|---|
| GET `cti/api/travel/scene/list/v2` | `getSmartTravelSceneList` | Query `vin` | 响应 `BaseResponse<I000>`（未定型，B1） |
| GET `cti/api/travel/scene/detail/v2` | `getSmartTravelSceneDetail` | Query `sceneId` (`long`) | `BaseResponse<SceneNew>` |
| POST `cti/api/travel/scene/execute` | `executeSmartTravelScene` | Body `SceneActionRequest` | `BaseResponse<I000>` |
| POST `cti/api/travel/scene/close` | `closeSmartTravelScene` | Body `SceneActionRequest` | `BaseResponse<I000>` |
| POST `cti/api/travel/scene/update/v2` | `updateSmartTravelScene` | Body `SceneNew` | `BaseResponse<I000>` |

说明：`@Gt`=POST body，`@InterfaceC0223Qc`=GET query（A1 文件头注释）。基址见 A1/B1：TSP `https://key.yurui.net.cn/`。

### 2.2 字符串中额外出现的 scene 路径（B3/B4，未在 A1）
| 路径（字符串证据） | 证据 | 可能用途（C，待确认） |
|---|---|---|
| `cti/api/travel/scene/continue` | B3:76765, B4 有 `scene/continue` 上下文 | 继续执行/恢复场景；与 B5“停止执行/继续”语义呼应。 |
| `cti/api/travel/scene/stop` | B3:76773 | 停止执行（区别于 close 关闭预约？待确认）。 |
| `cti/api/travel/scene/execute/history` | B3:76767 | 执行历史（v1）。 |
| `cti/api/travel/scene/execute/history/v2` | B3:76768 | 执行历史 v2。 |
| `cti/api/travel/scene/execute/query` | B3:76769 | 查询执行状态/结果（轮询候选）。 |
| `cti/api/travel/scene/getSceneExeStatus` | B3:76770, B4:199360/214465 | 查询场景执行状态（旧命名风格）。 |
| `cti/api/travel/scene/getSceneStatus` | B3:76771, B4:199372/214472 | 查询场景状态。 |
| `cti/api/travel/scene/detail` / `list` / `update`（无 v2） | 任务要求核对；B4 有 `getSceneStatus/getSceneExeStatus` 等旧命名，B3 明确出现 v2 + history/continue/stop/query；无 v2 的 detail/list/update 在本次字符串中未直接看到独立路径（C） | 可能是旧版接口或仅方法名残留；以 v2/现网实测为准。 |

B4 还出现 `ctlTravelSummer` / `ctlTravelWinter`（B4:196536/196537），像场景 code/业务键；B5 有“夏日出行/冬日出行/智慧出行/预约/执行中/停止/继续”等 UI 文案。

## 3. JSON/取值线索

来自 B3 `fanfan-strings.txt:46641-46642`（两段完整示例，原样含中文乱码但结构可读）：

- 顶层：`sceneId=72`，`sceneName="冬日出行"`（乱码可辨），`executeDuration=10`。
- `functionArray`：
  - `duration`：`userSceneFunctionId=187,functionId=130,openStatus=1`；param `duration` `number` `paramVal="10"` `paramValRange="1～10"` `unit:"min"`。
  - `T11Hhuanqi`（换气模式）：`userSceneFunctionId=188,functionId=131,openStatus=1`；param `T11H_ACStatus` `enum` `paramVal="1"` `paramValRange="[{\"key\":\"换气模式\",\"value\":\"1\"}]"`。
- `periodList`：
  - 示例1：`travelPeriod:[1,2,3,4,5,6,7], travelHour:22, travelMinutes:50, appointmentSwitch:1`。
  - 示例2：三条：`[1,7],0:50,1`；`travelPeriod:null,22:10,1`；`[1..7],22:50,1`（说明 period 可多条，且 `travelPeriod` 可为 null）。

取值线索（A+B）：
- `appointmentSwitch`：A2 默认 1 且 `isEnabled()==(==1)`；A3 列表侧兼容 1/"1"/true/on。B3 样例全为 1。**结论（B）**：1=开；0/其他=关（0 的显式样本未见，C）。
- `travelPeriod`：1-7 对应周一..周日（A2 `formattedRepeat` 映射）；null/空=仅一次（A2）。B3 同时出现全周、[1,7]、null。
- `openStatus`：1=开启（B3 样例）；0=默认/关闭（A2 默认 0）。无更多枚举证据（C）。
- `status`（SceneListItem）：`1 或 2` 被客户端视为执行中（A3 `isExecuting()`）；其它值含义未知（C）。
- `functionCode` 样例：`duration`、`T11Hhuanqi`；对应参数 `duration`、`T11H_ACStatus`（B3）。其它 code（夏日出行/座椅/除霜等）未在本次证据中出现（C）。

## 4. 与前端 `API-CONTRACT.md` 第 5 节映射

前端模型（B2）：`sceneKey(winter/summer)`、`active`、`appointment.enabled`、`items`、`times[{time(HH:mm),days(1-7),active}]`（最多 3 条）、`actions`。

| 前端字段 | 官方字段/来源 | 映射 | 置信度 |
|---|---|---|---|
| `sceneKey` (`winter/summer`) | `SceneListItem.sceneCode` / `SceneNew.sceneName` / B4 `ctlTravelWinter/ctlTravelSummer` | 通过 code 或 name 映射到 winter/summer；真实 code 值待 list/v2 实测确认 | C |
| `name` | `sceneName` | 直接映射 | A/B |
| `active`（是否激活执行中） | `SceneListItem.status` | `status==1||2 => active=true`（A3）；也可能需结合 execute/query 结果 | C |
| `appointment.enabled` | `PeriodVO.appointmentSwitch`（detail）或 summary `appointmentSwitch`/`periodCount` | detail：任一 period `appointmentSwitch==1` 或按产品定义；summary：`isAppointmentOn()`。注意 PeriodVO 默认 1 | B/C |
| `appointment.times[].time` | `travelHour`,`travelMinutes` | `formattedTime()` => `HH:mm` | A |
| `appointment.times[].days` | `travelPeriod` | 直接；`null/[]` 需映射为“仅一次”或空数组（前端需约定） | B/C |
| `appointment.times[].active` | 单条 PeriodVO 的 `appointmentSwitch==1` | 每条 period 自带开关；前端 time.active 可对应它 | B |
| `appointment.items`（ac/seat/defrost） | `functionArray[].functionCode/openStatus/paramArray` | 需按 functionCode/paramCode 建表映射；已知仅 duration/T11Hhuanqi。官方是通用功能数组，不是固定 items | C（关键缺口） |
| `actions` | `functionArray`（或 execute 行为） | 官方不直接暴露前端 action type；execute 是“执行该场景”，不是逐条 action | C |
| `times` 最多 3 条 | B3 示例给出 3 条 period | 官方至少支持多条（示例 3 条）；上限需实测 | C |

不确定点（需要实测/抓包确认）：
- `SceneListResponse` 实际 JSON 结构（`data` 是 list 还是 `{list:[]}`）。
- `sceneCode` 的真实取值（winter/summer 对应什么 code）。
- `status` 完整枚举（1/2 执行中；0/3/其他？）；`startTime` 单位。
- `openStatus` 除 0/1 外是否有其它值。
- `travelPeriod=null` 在创建/更新时是否被接受；“仅一次”在官方语义里是否等于 null。
- `execute/close` 返回的 data 内容（是否含 jobId/状态）；是否应轮询 `execute/query` 或 `getSceneExeStatus`。
- `update/v2` 是否要求带完整 functionArray（含 userSceneFunctionId/functionId/paramId）才能保存；缺字段是否会清空配置。
- 夏日出行/座椅加热/通风/后除霜对应的 functionCode/paramCode 表。

## 5. 缺口与联调顺序（只读优先）

先只读确认（不改车辆状态）：
1. `GET /cti/api/travel/scene/list/v2?vin=...`：确认响应结构、sceneId/sceneCode/sceneName/status/appointmentSwitch/periodCount/startTime 实际值。
2. `GET /cti/api/travel/scene/detail/v2?sceneId=...`：确认 winter/summer 各自的完整 `functionArray/paramArray/periodList`，建立 code 映射表。
3. 如 list/detail 不足，再只读试探：`GET execute/query`、`getSceneExeStatus?sceneId/vin`、`getSceneStatus`、`execute/history/v2`（参数未知，先小心试探）。

再做有副作用动作：
4. `POST execute`（`SceneActionRequest{sceneId,vin}`）：仅在用户明确要求时；记录返回体；之后用只读接口轮询状态。
5. `POST close`：停止/关闭执行（与 stop/continue 的差异实测确认）。
6. 最后 `POST update/v2`（`SceneNew`）：先用 detail 原样回写验证“无改动更新”是否安全；再改单个字段（如 appointmentSwitch 或某个 period）。避免首次就构造全新 functionArray。

风险提示（B/C）：update/v2 请求体是完整 SceneNew，字段缺失或 ID 丢失可能覆盖云端配置；联调前保存 detail 原始 JSON。
