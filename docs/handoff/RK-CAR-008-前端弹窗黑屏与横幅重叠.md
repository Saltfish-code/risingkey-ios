# RK-CAR-008 前端弹窗黑屏与横幅重叠

状态：部分完成（0.102 已修复 Toast 对比度、复核横幅不透明与 safeAreaInset 避让、遮罩弹窗隐藏横幅/Dock、补齐部分弹层配色；完整弹层重绘与系统弹窗真机复核留前端会话）
位置：
- `ios-spike/CarUI/CarRootView.swift:118-128`（根 `.sheet(item: $sheet)` 承载 `CarSheetContent`，注入 environment / `preferredColorScheme` / `presentationBackground`）
- `ios-spike/CarUI/CarRootView.swift:129-136`（SmartClimate 的 `.fullScreenCover`）
- `ios-spike/CarUI/CarRootView.swift:181-228`（`CarSheetContent` 内的横幅与 Toast 浮层）
- `ios-spike/CarUI/VehiclePageView.swift:31-38`、`TravelViews.swift:57-72`、`AccountPageView.swift:78-98`、`AccountPageView.swift:112-117`、`DebugDataView.swift:64-99`、`DebugDataView.swift:210-217`、`PresenceLoginPanel.swift:45-60`（子页面各自的 `.sheet`、`.alert`、`confirmationDialog`、`.fullScreenCover`）
- `ios-spike/CarUI/ControlHomeView.swift:862-909`、`:913-953`、`:957-994`；`TravelViews.swift:382-420`（自定义确认/提示弹窗）
- `ios-spike/CarUI/CarRootView.swift:92-95`、`:212-216`；`SmartClimateView.swift:37-41`（复核/回执横幅）
- `ios-spike/CarUI/CarTheme.swift:71-151`、`:183-185`（色板与默认值）；`CarComponents.swift:227-244`（Toast）
记录日期：2027-01-02
反馈版本：0.101 (111) `a1f806b`
提出：真机使用反馈（用户未提供截图）
对接：前端会话（`feat/frontend`）

## 现象

0.101 (111) 装到真机后，用户反馈两件事：

1. 弹窗“好像都是黑的，完全看不到文字”。可能涉及的弹层包括：设置类 `.sheet`（车窗、轮胎车门、停车、数字钥匙、操作日志、执行记录、探测、充电、账号、行程详情、时间编辑、数据采集探测、分享）、SmartClimate 全屏页、车辆提醒/后备箱/场景确认等自定义弹窗、退出登录 `.alert`、清空采集记录与新建轮次 `confirmationDialog`。
2. 横幅与已有页面内容或背景重叠：待现场核实横幅（`CarReviewBanner`）、指令回执卡片（`CarReceiptOverlay`）出现在页面顶部时压住页头或弹层头部，半透明底色让下方内容透出来。

没有截图，具体是哪个弹层、哪种系统外观/主题组合下出现，需要前端会话按下面的清单逐项复现确认。

## 原因线索

本轮只读代码定位，未在真机复现，以下都列为待核实线索。

### 一、弹层配色环境

- 颜色全部来自 `CarPalette`（`CarTheme.swift:75-151`），深色 `sheet` 为 `0x111722`、`text` 为 `0xF4F7FB`；浅色 `sheet` 为 `0xFFFFFF`、`text` 为 `0x0C1522`。两套色板自身是配套的，正常注入时不会黑底黑字。
- `CarPaletteKey.defaultValue = .dark`（`CarTheme.swift:183-185`）。任何弹层只要漏了 `.environment(\.carPalette, ...)`，就会静默回退到深色色板，再和系统弹层自身按 `colorScheme` 渲染的底色相撞。
- 各弹层的注入并不统一：
  - 统一注入的：`CarRootView.swift:118-128`（根 sheet）、`:129-136`（SmartClimate 全屏）、`AccountPageView.swift:88-98`（账号内二级 sheet）。都同时设置了 `preferredColorScheme` 和 `presentationBackground(p.sheet)`。
  - 只注入 palette 和 `presentationBackground`，没设 `preferredColorScheme` 的：`TravelViews.swift:57-65`（`TimeEditorSheet`）、`:66-72`（`ExecLogSheet`）、`DebugDataView.swift:64-73`（`ProbeSheet`）、`:75-83`（`ExtraProbeSheet`）。这几处依赖外层环境传递外观。
  - 完全没注入 palette / 外观的：`PresenceLoginPanel.swift:45-60` 的 `CaptchaSheet` 弹层（`NavigationStack` 直接包系统导航条）；`DebugDataView.swift:84-91` 的 `PreparedShareSheet`（`UIActivityViewController`，`DebugDataView.swift:1305-1318`）。
  - `AccountPageView.swift:112-117` 的 `.fullScreenCover`（`CarDebugHost` / `GarageRoot`）没有注入 environment；`CarDebugHost`（`DebugDataView.swift:6-17`）取的是环境里的 `colorScheme` 生成色板。
- 系统弹窗本身不读 `CarPalette`：`AccountPageView.swift:80-87` 的 `.alert("退出登录？")`、`DebugDataView.swift:92-99` 和 `:210-217` 的 `confirmationDialog`，它们的底色、文字色由 presentation 的 `colorScheme` 决定，和外层 `preferredColorScheme` 是否落到 presentation 上直接相关。需要真机确认系统弹窗与自定义 palette 同时出现时的实际渲染。
- 需逐处核对：`.preferredColorScheme` 设在被呈现的弹层内容上是否生效（尤其嵌套 sheet：根 sheet 内 `AccountPageView.swift:88-98` 再开 sheet；SmartClimate 全屏内 `TravelViews.swift:57-72` 再开 sheet）；App 主题选“日间/夜间”而系统外观相反时，各弹层的 `palette` 与系统 `colorScheme` 是否错位。

### 二、自定义遮罩弹窗

- 三处首页自定义确认弹窗：`ControlHomeView.swift:862-909`（开启场景确认）、`:913-953`（车辆提醒）、`:957-994`（后备箱确认），以及行程页 `TravelViews.swift:382-420`（关闭预约确认）。
- 结构一致：`ZStack { Color.black.opacity(0.55).ignoresSafeArea() 遮罩；卡片 .background(RoundedRectangle.fill(p.sheet))，文字用 p.text / p.text2 }`（遮罩在 `ControlHomeView.swift:866`、`:915`、`:959`、`TravelViews.swift:384`；卡片底色在 `:904`、`:948`、`:989`、`TravelViews.swift:416`）。
- 层级问题：这些弹窗在 `ControlHomeView.swift:138-146` 的 `ZStack` 里，是页面的子层；而横幅、Toast、Dock 在 `CarRootView.swift:92-108` 的上一层 `ZStack` 里。结果是自定义弹窗的黑色遮罩盖不住横幅和 Dock，弹窗打开时顶部横幅仍浮在遮罩之上，看起来互相重叠。
- 颜色问题待核实：卡片底色用 `p.sheet`、文字用 `p.text`，本身配套；但如果 `ControlHomeView` / `TravelRootView` 的 `@Environment(\.carPalette)` 取到的是默认深色而弹窗内容取自另一个环境，或 `CarSecondaryButtonStyle`（`CarComponents.swift:69-80`，底色 `p.surface2` 是白色低透明度）叠在 `p.sheet` 上，反差可能不足。需要按浅色/深色各看一遍。

### 三、横幅与浮层缺少避让

- `CarRootView.swift:92-95`、`:212-216`、`SmartClimateView.swift:37-41` 三处都把 `CarReviewBanner()` 和 `CarReceiptOverlay()` 直接放进 `ZStack(alignment: .top)` 顶层，没有 `safeAreaInset`、没有占位、也没有顶部偏移。它们不参与布局流，直接压在页面顶部内容上：首页顶栏、车辆页页头、`CarSheetHeader`（`CarComponents.swift:128-154`）、SmartClimate 的 `topBar`（`SmartClimateView.swift:21-24`）。
- `CarReceiptOverlay` 自身有 `.padding(.top, 6)`（`CarComponents.swift:327`），`CarReviewBanner` 没有任何顶部内边距（`CarComponents.swift:428-469`）。
- `CarReviewBanner` 的底色是 `RoundedRectangle.fill(p.amberSoft)`（`CarComponents.swift:456-459`），`amberSoft` 是琥珀色 0.14（深色）/ 0.13（浅色）透明度。半透明底叠在页面内容上，底下的文字和色块会透出来，是“横幅与已有背景重叠”的直接来源之一。
- 顶部 `safeAreaInset` 只放了下层的返回/预览条：`CarRootView.swift:110-114`、`CarSheetContent` 的 `:222-226`、`VehiclePageView` 行程详情内的 `CarPreviewStrip`（`VehiclePageView.swift:620-622`），横幅不在这套避让里。
- 横幅/回执同时挂在根视图和每个 sheet 的 `CarSheetContent` 里，sheet 打开时两处实例都在刷新，注意不要重复呈现。
- Toast：`CarRootView.swift:106-108` 的 `CarToastLayer(bottomPadding: 86)` 给 Dock 留了位置，`CarSheetContent` 的 `:218-220` 与 `SmartClimateView.swift:43-45` 是 `bottomPadding: 18`。Toast 是 overlay，不占布局，需要确认在各类 detent（medium / large / 账号 large）下不和 Dock、底部按钮、拖拽指示条重叠。
- 已确认的对比度问题：`CarToastView`（`CarComponents.swift:227-244`）文字用 `p.text`，底色却固定深色胶囊 `p.isDark ? 0x1B2330 : 0x10151E`（`:238`）。浅色主题下 `p.text = 0x0C1522`，深色字压深色底，基本等于看不到文字。和其他“弹窗全是黑的”反馈可能同源，但这条是 Toast，范围有限。

## 建议改法

本轮只记录，不改代码。以下由前端会话确认后统一处理，具体实现听前端会话的。

### 弹层配色统一

- 抽一个统一的弹层修饰器（例如 `carSheetChrome(scheme:)`），给所有 `.sheet` / `.fullScreenCover` 内容一并注入 `environment(\.carPalette, ...)`、`preferredColorScheme(...)`、`presentationBackground(...)`，把 `CarRootView.swift:118-128`、`AccountPageView.swift:88-98`、`VehiclePageView.swift:31-38`、`TravelViews.swift:57-72`、`DebugDataView.swift:64-83` 全部走同一条路径。
- 补齐漏注入的点：`PresenceLoginPanel.swift:45-60` 的验证码 sheet、`AccountPageView.swift:112-117` 的全屏覆盖。`PreparedShareSheet` 是系统控制器，确认跟随 presentation 的 `colorScheme` 即可。
- 不依赖 `CarPaletteKey.defaultValue = .dark` 兜底；可以考虑把默认值改成一个明显可见的配色，或在 debug 下断言，防止漏注入。
- 浅色/深色两套下逐个弹层核对：背景色与文字色始终配对（`p.sheet` 配 `p.text`/`p.text2`，卡片底色配对应前景），`CarToastView` 换成前景和底色成对的组合（浅色下改用浅底深字，或深底固定白字）。
- 系统 `.alert` / `confirmationDialog`：确认 presentation 的 `colorScheme` 与页面一致；如果 iOS 版本上系统弹窗与自定义 `preferredColorScheme` 冲突，考虑改用统一的 `carPalette` 自定义弹窗，而不是系统弹窗。

### 自定义遮罩弹窗

- 让遮罩真正盖住整页：把自定义确认弹窗提到和横幅、Dock、Toast 同一层级（或根级 `.overlay`），或者弹窗打开时隐藏/禁用横幅和 Dock 的交互，避免出现“遮罩上没有盖住横幅”的层叠。
- 遮罩层不参与文字渲染，保持 `Color.black.opacity(0.5~0.6)` + `.ignoresSafeArea()` 即可；卡片底色、描边、文字、按钮成对取色板；在浅色和深色下都确认文字可读。
- 补一个可点区域以防误触：遮罩点击关闭、卡片内点击不关闭。

### 横幅与 Toast 避让

- 把 `CarReviewBanner()` / `CarReceiptOverlay()` 从 `ZStack` 顶层挪进布局流：用 `.safeAreaInset(edge: .top)` 挂到根视图、`CarSheetContent`、`SmartClimateRootView` 上，让页面内容自动下移；或者给横幅预留固定顶部高度。sheet 内要避开 `CarSheetHeader` 和拖拽指示条。
- 横幅底色改成不透明卡片（例如 `p.sheet` 或 `p.surface` 为底 + `p.amber` 描边），不再用半透明 `amberSoft` 直接叠内容；文字和底色按色板成对。
- 核对 `CarToastLayer` 的 `bottomPadding`：根页面 86 与 Dock 的关系，sheet 内 18 与底部按钮、各 detent 的关系；避免 Toast 和 Dock/横幅/确认弹窗重叠。
- 检查同一时刻是否同时出现横幅与回执卡片（`CarReviewBanner` 在 `activeReceipt != nil` 时已隐藏，回执卡片出现时横幅应让位）。

### 不在范围内

- 本轮只记录，不改任何 Swift、配置或测试代码。
- 不改 `KeyPresenceApp.swift` 的无感/恢复/健康/重连/RSSI/Rearm 逻辑。
- 不涉及车控指令、数据接口和文案；只处理界面配色、层级与避让。

## 验证方式

改完后在真机或可复现环境逐项确认，建议逐步截图存档：

1. 外观组合：系统浅色 + App 跟随系统、系统深色 + App 跟随系统、系统浅色 + App 夜间、系统深色 + App 日间，四种组合各走一遍。
2. 逐项打开所有 `.sheet`：车窗、轮胎车门、停车、数字钥匙、操作日志、执行记录、充电、探测、账号（从根进入）、账号内二级 sheet（探测/调试等）、行程详情（车控首页和车辆页两处入口）、SmartClimate 内的时间编辑与执行记录、数据采集页的 `ProbeSheet` / `ExtraProbeSheet` / 分享 sheet、登录验证码 sheet。每处确认：背景与文字反差正常，没有黑底黑字、看不到文字或整块发黑。
3. 逐项打开自定义确认/提示弹窗：开启场景确认、车辆提醒、后备箱确认、关闭预约确认。确认：文字可读、遮罩完整盖住页面（包括顶部横幅和底部 Dock）、点遮罩可关闭、按钮可见可点。
4. 系统弹窗：退出登录 `.alert`、清空采集记录与新建轮次 `confirmationDialog`，确认在两种外观下系统弹窗底色与按钮可读，不与自定义 palette 冲突。
5. 横幅：触发一次指令结果未确认的场景，确认待现场核实横幅与回执卡片出现时把页面内容向下推，不压住页头/弹层头部/拖拽条，底色不透明、文字清楚；回执卡片出现时横幅让位。
6. Toast：触发 toast，在根页面（Dock 上方）、sheet 内（底部按钮上方）各看一次，确认文字可读、不和 Dock/按钮重叠。
7. 离线横幅与预览条：确认 `CarPreviewStrip` 与新增的顶部避让不互相挤压。
8. 若复现出具体是哪一个弹层/哪一种外观下黑屏，把截图和步骤补到本文件下面，方便集成会话和前端会话对齐。

## 前端后续补丁：统一弹层表面与自绘确认弹窗（feat/frontend 本地提交，待 main 合并）

针对“不只是智慧空调的 Toast，其他弹窗也发黑/看不到字”的反馈，本轮把弹层分成三类逐项兜底：

1. **所有 CarUI 的 `.sheet` / `.fullScreenCover`**：内容最外层统一加 `.carSheetSurface()`（`p.sheet.ignoresSafeArea()`）或 `.carPageSurface()`（`p.bg.ignoresSafeArea()`），同时保留 `.presentationBackground(p.sheet)`、`.preferredColorScheme(...)` 与 `carPalette` 注入。即使嵌套 sheet 或某些系统版本上 `presentationBackground` 不生效，内容底下也一定是当前色板底色。覆盖：根 sheet、账号内二级 sheet、两处行程详情、SmartClimate 的时间编辑/执行记录、验证码 sheet、Debug 的 Probe/ExtraProbe/AutoLog/分享 sheet、SmartClimate 全屏、CarDebugHost 全屏、旧版车库全屏。
2. **所有 CarUI 的系统 `.alert` / `.confirmationDialog` 改为自绘 `CarConfirmDialog`**（CarPalette 的 `p.sheet` 卡片、`p.text`/`p.text2` 文案、`p.surface2`/`p.accent`/`p.redSoft` 按钮、黑色遮罩；不用系统弹窗配色）：
   - 账号页退出登录确认（原 `.alert("退出登录？")`）
   - 数据采集页清空本地采集记录确认（原 `confirmationDialog`）
   - 数据采集页新建本次采集确认（原 `confirmationDialog`）
   - 自动记录页清空自动记录确认（原 `confirmationDialog`）
3. **旧版车库（GarageRoot）**：从账号页或快捷方式进入时统一强制 `.preferredColorScheme(.dark)` + `.environment(\.carPalette, .dark)` + `.carPageSurface()`，与旧版 R7Theme 的深色写死配色保持一致，避免旧界面的系统 sheet/弹窗在系统浅色外观下错位发黑。

仍待真机复核：旧版车库内部（Field/Snapshot 等旧页面）自身的系统 `.confirmationDialog`、系统分享面板，以及四种外观组合下的全部弹层截图。若某处仍发黑，请补充具体入口和外观组合。
