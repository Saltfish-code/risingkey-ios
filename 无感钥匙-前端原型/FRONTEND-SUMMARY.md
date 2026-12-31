# RisingKey 飞凡 R7 车控前端原型 · 交接总结

> 对应原型版本：v6（单文件可运行版位于同目录 `index.html`）  
> 用途：作为接下来「整个 App 开发任务」的 UI / 交互基线、状态机参考和接口约定参考。  
> 性质：纯前端演示原型，不含后端、真实蓝牙、真实登录与真车通信。

## 1. 目录里有什么

| 文件 | 说明 |
| --- | --- |
| `index.html` | **单文件可运行版**：CSS、JS、字体、图片、图标全部内嵌（base64 / data URI），双击即可离线打开，不依赖 `assets/`。约 2.4MB。 |
| `src/index.html` | 拆分版入口：引用同目录 `styles.css` 与 `app.js`；图片已内嵌为 data URI，放在一起也能直接运行。 |
| `src/styles.css` | 原始样式文件（字体已内嵌为 data URI，约 1.1MB，其中大量是 base64）；夜间 / 日间两套主题全部在这里。 |
| `src/app.js` | 原始逻辑文件（未压缩、无框架、无构建），状态机、指令回执、弹窗、长按、路由、预约数据与渲染都在里面。 |
| `API-CONTRACT.md` | 前端需要的 BFF 接口约定：登录、状态快照、指令与回执、数字钥匙、场景 / 预约配置、执行记录，以及与已知飞凡接口的对应。 |
| `PROTOTYPE-README.md` | 原型完整说明（设计取舍、交互约定、能力边界、版本记录）。 |
| `preview-gallery.html` | 轻量截图集（12 张关键界面，内嵌压缩后的 JPEG，约 400KB），方便不打开原型也能快速看全貌。 |
| `FRONTEND-SUMMARY.md` | 本交接文档。 |

本地原始工程仍在 `C:\Users\Admin\risingkey-design\`，保留未内嵌的 `assets/`（原始字体子集、WebP 车图与座舱图）以及 16 张 2x 原始 PNG 预览在 `preview/`。GitHub 目录为了只靠文本文件即可运行，把二进制素材内嵌进了 HTML/CSS。

## 2. 技术栈与运行方式

- 纯静态前端：`index.html` + `styles.css` + `app.js`，无框架、无打包器、无 npm 依赖。
- 目标画布：手机 393×852；同时验证过 390×844 全屏。桌面预览时工作台会按比例缩放手机画布。
- 运行：直接双击 `index.html`（单文件版），或 `src/index.html`（拆分版，确保三个文件在同一目录）。全部离线可用，不发任何网络请求。
- 字体：中文 Noto Sans SC 400/500/600/700，数字 / 英文 Manrope 500/600/700/800；均按页面实际用字做了本地子集（约 460KB，OFL 许可）。
- SVG 图标：全部内联在 `index.html` 顶部 sprite（`<symbol id="i-*">`）；空调图上的原厂功能图标（前 / 后除雾、座椅加热 / 通风）是从夜间座舱图提取的透明蒙版，以 data URL 内嵌在 `styles.css` 中做 `mask-image`（避免 `file://` 下 CORS 拦截）。

## 3. 页面与功能地图

### 3.1 底部两个入口：车控 / 车辆

**车控（首页，一屏不滚动）**

- 顶栏：车型、在线点、同步按钮、位置行「世纪大道 · P2 · B2 层」；告警时出现琥珀色提醒按钮。
- 右上角头像：未登录为人物轮廓图标；已登录显示用户设置的头像（6 个预设渐变图标或上传的本地图片）。点开「我的」弹层。
- 续航区：大续航数字 + 电量条 / 百分比；**充电状态直接显示在电量条这一行**（绿色进度条 + 柔光 + 绿色百分比 + 闪电 + 「充电中 · 约 32 分钟」），未充电是普通蓝色条；不再单独占一行。
- 上次行程：电量条下方一行小字「上次行程 · 今天 08:42 · 18.4 km」，不显示起终点，点按直接打开行程详情弹层。
- 车模：官方 R7 白车（日间）/ 黑车（夜间）；右上小钥匙图标按钮（无框无底，加粗钥匙图形，34×34 透明点按区，与头像同宽并中心对齐；灰色 = 未连接 / 未启用，品牌蓝 = 已连接且无感解锁可用），点按进入数字钥匙弹层。
- 车模下方小字（`#heroLog`）：有操作记录时显示最近一条指令（带状态图标、时间；点按打开「操作记录」弹层）；没有操作记录时显示最近启用的一条预约（如「智能出行 · 冬日出行 已预约 · 07:30」，点按进入「智慧出行」tab）。
- 四个快捷位：车门已锁 / 已解锁（长按解锁、单击上锁，0.6 秒）、车窗已关 / 左前通风 / 车窗通风 / 车窗全开 / 车窗未关（点开即进「全关 / 透气 / 全开」三选一弹层）、后备箱已关 / 已开（确认弹窗 + 按住打开）、寻车 / 寻车中。
- 智慧空调摘要卡：四列「空调已关/已开」「目标温度（关闭时 --）」「夏日出行」「冬日出行」+ 右上预约胶囊（如「已预约 冬日 3 个」「已预约 夏日·冬日」「未预约」）。颜色规则：未预约灰色；已预约图标仍为灰色、文字改为「已预约」；只有「已开启 / 备车中」才用场景橙色 / 蓝色。点卡片任意位置进入全屏页。
- 底部速览条已按需求删除，不在代码和界面中。

**车辆（一屏不滚动，分为「状态 / 行程」）**

- 头部：标题、在线点、同步按钮；右侧分段切换「状态 / 行程」。
- 状态页（参照官方「状态详情」）：
  - 顶部元信息：车内温度 + 上次更新时间。
  - 原厂俯视车图（夜间用深色官方图，日间用由深色原图调色得到的浅色版），四轮胎压按轮位贴在车侧，异常变琥珀色；点车图进入胎压与门窗弹层。
  - 电量条：状态文案 + 续航 + SOC 进度线；正常「电量 78% · 健康 96%」、充电中薄荷绿「充电中 · 约 32 分钟到 90%」、低电「电量偏低 · 17%」（≤15% 红色）。
  - 四项健康：总行驶里程、动力电池（正常 / 充电中 / 电量偏低 + 健康度）、12V 蓄电池（正常 / 电量偏低 + 电压）、胎压监测（正常 / 某轮偏低 + 数值）。放在同一张分组面板里，用细分隔线分 2×2，不是独立小卡。官方「车辆电机监测」暂无数据，使用 12V 蓄电池替代。
  - 明细入口三行：门窗与后备箱、空调（进智慧空调页）、停放位置。
- 行程页：今日 / 近 7 天汇总、柱状图、最近 4 条行程，点行进行程详情弹层。

### 3.2 全屏页「智慧空调 / 智慧出行」（两个 tab）

顶部固定返回按钮 + 两个 tab + 右侧空调状态胶囊（仅在智慧空调 tab 显示）。

**Tab 1：智慧空调（默认一屏不滚动）**

- 座舱图：`assets/ac-cabin-light.webp` / `ac-cabin-dark.webp` 跟随主题切换；图上功能按钮按原厂位置标定（`--hf-* / --hhl-* / --hhr-* / --hvl-* / --hvr-* / --hrr-*` 等 CSS 变量，日夜两套坐标）。
- 图上按钮：前风挡除雾、后窗除雾、主驾加热、副驾加热、主驾通风、副驾通风；图标用原厂图标蒙版；白色圆钮（日间）/ 深色玻璃圆钮（夜间）；加热 / 除雾激活橙色，通风激活蓝色。
- 座椅档位：每个座椅按钮下方 3 条小横线，灰白 = 未开启，有颜色 = 开启，每条横线一档；连续点按按 `0→1→2→3→0` 循环；加热与通风互斥。
- 温度步进：`− 22.0°C +`，步进 0.5°C，范围 18–32°C，空调关闭时调温自动开启；状态行「制冷中 / 制热中 · 约 10 分钟后自动关闭」。
- 三个快捷操作：快速降温（18°C）、空调开关、快速升温（32°C）。
- 等待回执时页面顶部浮出「空调控制」卡片：车辆网络状态、车辆在线状态、车辆当前状态、执行结果；确认后隐藏并 toast 提示。
- 底部提示：点按图上图标切换座椅档位与除雾。

**Tab 2：智慧出行（预约设置）**

- 列表视图：夏日出行 / 冬日出行两张渐变卡片（显示「暂无预约行程」或「已预约 N 个行程」），右侧圆形电源开关（绿 = 开启 / 白 = 关闭）；底部「执行记录」入口与说明文字。点卡片进详情。
- 详情视图：返回「全部出行」；场景头图与说明；预约开关、已预约数量；「包含功能」各项可勾选（冬日：空调调温 26°C、主驾加热、副驾加热、后窗除雾；夏日：空调调温 22°C、主驾通风、副驾通风）；「预约出行」列表（每条含启用勾选、时间、星期摘要；最多 3 条；点时间行编辑）；「添加预约时间」按钮（满 3 条禁用）；「立即执行一次」按钮；底部「执行记录」。
- 时间编辑弹层（`data-sheet="time"`）：小时 / 分钟双滚轮（小时 00–23、分钟 00–59 任意分钟，滚动自动吸附，点选可跳转），顶部大号「预约完成时间」；星期可多选（周一至周日），另有工作日 / 周末 / 每天快捷；编辑已有时间时可删除；保存后即时回写详情。
- 关闭已启用的预约：居中确认弹窗「确定冬日出行关闭？」，带「不再提醒」勾选（写入 `state.prefs.confirmSceneOff`）；开启时若没有启用时间会自动启用已有时间。
- 执行记录弹层（`data-sheet="execLog"`）：显示预约与手动执行记录（场景图标、日期时间、类型、状态）。

### 3.3 其它弹层 / 弹窗

- 二级弹层：车窗（三选一）、胎压与门窗（俯视车图 + 四轮胎压 + 锁 / 车窗 / 后备箱状态）、停放位置（静态示意地图 + 停留时间 + 寻车）、数字钥匙（无感解锁开关、灵敏度、设备 / 通道 / 最近认证 / 有效期）、操作记录（最近指令及回执）、执行记录。
- 「我的」弹层：已登录视图（头像、昵称、手机号、车辆卡、登录设备、数字钥匙、外观、状态通知、触感反馈、退出登录）与未登录视图（登录表单）；头像选择器内嵌在资料下方（6 个预设 + 上传本地照片，FileReader 读取为 dataURL，仅内存保存，不回传）。
- 居中弹窗：车况提醒（低电 / 胎压 / 12V）、车辆离线（唤醒车辆）、打开后备箱确认（按住打开）、退出登录确认、关闭场景预约确认。
- Toast：顶部 / 页面底部胶囊提示，类型 info / ok / warn / err。

## 4. 状态模型（app.js）

`BASE_STATE` 是唯一状态源，`makeState(preset)` 克隆它并生成 6 组预设：`locked / active / winter / warn / offline / charging`。

关键字段：

```js
state = {
  online, syncedAt,
  vehicle: { model, vinTail, locked, bleConnected, passiveArmed, keySensitivity },
  windows: { fl, fr, rl, rr },          // 0 关 / 1 通风 / 2 全开
  trunkOpen,
  climate: { power, target, mode, cabin, outside, frontDefrost, rearDefrost,
             driverHeat, passengerHeat, driverVent, passengerVent, wheelHeat },
  battery: { soc, range, charging, chargeLimit, remainMin, soh },
  telemetry: { odometer, consumption, voltage12v, tires: {fl,fr,rl,rr}, parked, place, parkedMin },
  key: { lastAuth },
  scenes: { winter:{active,running,stop,step,total}, summer:{...} }, // 立即备车运行态
  appointments: {
    winter: { enabled, items:{ac,driverHeat,passengerHeat,rearDefrost},
              times:[{ time:'07:30', days:[1,2,3,4,5], active:true }, ...最多3条] },
    summer: { enabled, items:{ac,driverVent,passengerVent}, times:[...] }
  },
  execLog: [{ scene, date, time, kind, status }],
  prefs: { theme:'auto|light|dark', notifications, haptics, confirmSceneOff },
  account: { loggedIn, name, phone, avatar:{ type:'preset', id:'av1' } | { type:'upload', dataUrl } },
  trips: TRIPS
}
```

运行态变量：`activeTab / vseg / tripPeriod / activeSheet / acPageOpen / acTab / acDetailScene / timeDraft / avatarPickerOpen / pending{lock,windows,trunk,climate} / runtime{seeking...} / logs / climateTask` 等。

切预设 `applyPreset(name)` 会重置状态与日志，仅保留 `prefs`、`account`、`keySensitivity`。头像 / 偏好不写 localStorage，刷新即回默认。

关键模拟 / 后续要接后端的入口：`makeState / applyPreset`、`manualSync / wakeUp`、`triggerUnlock / triggerLock / sendWindows / confirmOpenTrunk / toggleSeek`、`applyClimate / tempStep / toggleAC / quickClimate / toggleDefrost / toggleFrontDefrost / cycleSeatLevel / setLevel`、`runScene / requestToggleTravelScene / saveTimeDraft / deleteTimeDraft`、`submitLogin / doLogout / sendCode`；`logs` / `logStart` / `logDone` 负责回执记录。

## 5. 接口约定与已知边界（详见 API-CONTRACT.md）

- 接口：`/auth/sms-code`、`/auth/login`、`/auth/logout`、`/me`、`/vehicles`、`/vehicles/{vin}/state`、`/vehicles/{vin}/wakeup`、`/vehicles/{vin}/commands` + `/commands/{id}`、`/vehicles/{vin}/trips`、`/vehicles/{vin}/key`、`/vehicles/{vin}/scenes`、`/scenes/{sceneKey}/execute|close`、`PUT /scenes/{sceneKey}/appointment`、`/scene-jobs`、`/vehicles/{vin}/scene-jobs?limit=12`。
- 指令：锁 / 解锁、空调开关、目标温度 18–32℃（步进 0.5）、后窗除雾、主副驾座椅加热 / 通风（0–3 档）、车窗（vent / close / open）、打开后备箱（仅开）、寻车开始 / 停止、立即执行 / 关闭场景、保存预约。
- 原型里前风挡除雾是新增项 `climate.setFrontDefrost`，来自官方示意图，但真实指令类型尚未确认，接入前需真车或抓包验证。
- 「约 10 分钟后自动关闭」是官方 App 提示文案，前端只展示、不自行计时；若车辆无此行为需删掉。
- 未做的控制：充电启停、设置充电限值、预约充电、哨兵、远程摄像头、迎宾灯、充电口开合、风量 / 内循环、方向盘加热（无真车依据或已逆指令中没有）。
- 官方「车辆电机监测」暂无数据接口，暂以 12V 蓄电池替代，不编造检测结果。
- 后端 `application` 内部字段名尚未真车确认；界面统一呈现「下发中 → 等待回执 → 已确认 / 未确认」。

## 6. 视觉与设计约定（新 App 建议沿用）

- 两套主题：「夜色座舱」深色（默认）+「晨光」日间；自动模式 06:00–18:00 浅色，其余深色，手动可覆盖。
- 设计原则：主界面不描边、不堆叠阴影，只留页面底色 + 一层分组底色；大数字、少文字；重要异常用居中弹窗；确认类危险操作要长按 / 按住。
- 字体：Noto Sans SC（中文）+ Manrope（数字 / 英文），严格使用本地子集；新增文案后需重新子集化，避免缺字。
- 图片随主题：侧视白车 / 黑车、俯视浅色 / 深色、座舱日 / 夜四组素材；所有颜色状态都通过 CSS 变量切换。
- 一屏约束：首页、车辆状态、行程、智慧空调 tab 在 393×852 与 390×844 均不滚动；智慧出行详情与时间弹层按内容滚动。

## 7. 素材来源与版权注意

- 侧视图 `assets/r7-white.webp / r7-black.webp`：飞凡官网 CDN，仅作个人原型演示。
- 俯视车图深色版、座舱日 / 夜图：来自你提供的官方 App 录屏 / P 图；浅色俯视车由深色原图调色得到。功能图标由夜间座舱图提取。
- 上述官方图仅适合作为内部原型与设计参考；**正式对外发布或上架前，请替换为自有或已授权素材**。字体为 SIL Open Font License。

## 8. 已验证内容

- 浏览器：Microsoft Edge Headless（Playwright）本地 `file://` 打开；控制台 0 报错。
- 尺寸：393×852 下日 / 夜 × 6 预设的首页、车辆状态、行程全部不滚动（852/852）；390×844 首页 / 车辆 844/844；智慧空调 tab 一屏（754/754）。
- 交互：长按解锁 / 上锁、车窗三选一、后备箱确认 + 长按、寻车、空调开关 / 温度 / 快速降温升温 / 图标档位 / 除雾、预约列表与详情、时间双滚轮增删改（最多 3 个）、星期多选、立即执行、执行记录、关闭确认与「不再提醒」、头像预设 / 上传、退出登录 / 重新登录、低电 / 胎压 / 离线提醒与「查看车辆」、行程详情。
- 文本：程序化重叠检查覆盖 48 个首页 / 车辆状态组合（393 与 390 两档宽度 × 日夜 × 6 预设），无文字重叠。

## 9. 已知限制 / 技术债

- 纯前端模拟：没有真实登录、蓝牙、网络、持久化；切换预设会重置预约与执行记录（偏好与账号保留）。
- 预约只做配置和界面模拟，「到点自动执行」需要后端调度；执行记录里的历史条目是初始演示数据，手动执行后会追加「今天 · 手动」条目。
- 充电管理只有只读展示，没有充电启停 / 预约充电 / 充电限值设置。
- 上传头像只保存在当前内存状态，不写入本地或服务器。
- 旧版本样式（早期俯视 SVG、底部速览条、旧 `sheet-climate` 等）仍有一部分留在 `styles.css` 中未删除，只增不减以降低回归风险；新 App 重写时可以直接丢弃未引用的选择器。
- 单文件版 `index.html` 约 2.4MB，因为所有字体、图片、图标都内嵌为 base64；仅适合原型分发，不适合直接作为生产加载方案。

## 10. 给新 App 开发任务的建议

1. **把本原型当成交互验收基线**：页面结构、状态文案、颜色语义、一屏约束、重要弹窗先按原型对齐；需要调整时再单独立项。
2. **组件拆分建议**：AppShell / HomeTopBar / LastTripLine / RangeSoc / KeyButton / HeroLog / QuickActions / CabinSummary / VehicleStatusHeader / TopCarTires / EnergyBar / HealthGrid / DetailLinks / ClimateCabinHotspots / ClimateControl / TravelList / TravelDetail / TimeWheelSheet / PoseSheet / ModalHost。
3. **状态与传输解耦**：把 `app.js` 的 `BASE_STATE`、`derive()`、render 函数原样迁到状态层；把第 4 节的模拟入口替换为 `API-CONTRACT.md` 的请求与回执轮询，保留 `pending` / `logs` 机制。
4. **按优先级开发**：登录与账号 → 车辆快照 → 锁 / 窗 / 后备箱 / 寻车 → 智慧空调（图热点 + 座椅档位 + 回执）→ 智慧出行（预约设置 + 后端调度）→ 车辆状态 / 行程 → 离线 / 低电 / 胎压 / 12V 提醒 → 数字钥匙（若做后台无感）。
5. **素材先替换再上线**：官方图片仅个人原型使用，正式发布前替换；字体可继续使用 OFL 子集方案，但新增页面文案需重跑子集脚本。
6. **保留手动测试脚本经验**：原型里的 Playwright 检查点（一屏高度、控制台 0 错、长按计时、回执等待、预约时间滚轮）可以直接移植成 E2E 用例。
