# RK-CAR-009 前端图标资源制作清单（交付给出图模型）

- 状态：进行中（第一批 30 个已交付，第二批 27 个待补）
- 位置：`docs/handoff/RK-CAR-009-图标资源制作清单.md`
- 来源：`feat/frontend` 设计稿与前端图标需求整理；本单用于把图标制作交给出图模型
- 日期：2027-01-02
- 对接：主会话 / `feat/frontend` / 出图模型
- 资产总账：前端自定义图标总计 57 个 = 设计稿 SVG 图标 53 个 + 座舱热点蒙版 4 个。
  - 第一批 30 个已交付（26 个 SVG 图标 PNG + 4 个 `ac-ic-*` 热点蒙版 PNG），成品在 `docs/handoff/icon-deliverables/`，另有汇总图 `_contact_sheet.png`。
  - 第二批还需补 27 个 SVG 图标（见下文“第二批补齐清单”）。
  - **前 30 个已交付的成品不要重做，也不要覆盖。**

## 目标

把前端需要的 57 个自定义图标全部出完，不改代码。第一批 30 个已完成；第二批 27 个 SVG 图标需一次补完，规格与第一批保持一致。出图模型只需要按本单导出 PNG 到指定目录。

## 项目地址与目录

- GitHub：`https://github.com/Saltfish-code/risingkey-ios`
- 本机主工作区（最终 main 工作区）：`C:\Users\Admin\risingkey-ios-carkey`
- 设计稿源（只读参考）：`C:\Users\Admin\risingkey-design`
  - SVG sprite 图标：`C:\Users\Admin\risingkey-design\index.html`（`<symbol id="i-...">`）
  - 座舱热点蒙版样式：`C:\Users\Admin\risingkey-design\styles.css`（`.ac-ic-front` / `.ac-ic-heat` / `.ac-ic-vent` / `.ac-ic-rear`，128×128 透明 PNG mask，base64 内嵌）
  - 预览图：`C:\Users\Admin\risingkey-design\preview\*.png`
- 已放进项目的 HTML 原型渲染效果图（用户认可的视觉基线，出图/接入都先看这里）：
  - 预览图目录：`C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\reference-preview\`
  - 共 16 张：`01_control_dark.png`、`02_control_light.png`、`03_control_light_winter.png`、`04_vehicle_status_light.png`、`05_vehicle_trips_dark.png`、`06_key_sheet_dark.png`、`07_ac_page_light.png`、`07b_travel_list_light.png`、`07c_travel_detail_light.png`、`07d_ac_page_dark.png`、`08_tire_sheet_light.png`、`09_location_sheet_light.png`、`10_account_light.png`、`11_alert_modal_dark.png`、`12_overview_light.png`、`13_overview_dark.png`
  - 可交互 HTML 原型：`docs/frontend-prototype/index.html`、`docs/frontend-prototype/preview-gallery.html`、`docs/frontend-prototype/src/`
- 本清单输出目录：`C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\`

## 输出目录

- 所有 PNG 输出到：`C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\`
- 目录已创建；不要放任何假图、占位图、重复图。
- 只输出 PNG 文件（可选额外输出一张 `_contact_sheet.png` 汇总图），不要改 Swift/资源目录/配置/设计稿。

## 统一规格

### 普通图标（53 个）

- 尺寸：`72×72px` 透明 PNG（对应 24pt @3x；SVG viewBox 24 导出）。
- 例外：`icon_car_side.png` 因设计稿 viewBox 为 `28×20`，导出 `84×60px`（保持比例，不要硬塞成正方形）。此为第一批唯一例外；第二批 27 个全部是 viewBox `0 0 24 24`，统一 72×72，无 84×60 例外。
- 颜色：纯黑 `#000000` 或纯白 `#FFFFFF` 单色（任选其一，保持整批一致）；透明背景。
  - 第一批实际交付为纯黑 `#000000`、透明背景。**第二批沿用纯黑 `#000000`、透明背景、72×72**，与第一批成品保持一致。
- 用途：代码里会用 template tint 着色，不需要日/夜两套。
- 内容：只导图标本体，不要圆形底、按钮底、阴影、渐变、文字、描边外发光。
- 风格：按设计稿原 SVG 路径重绘/渲染，保持线条比例（多数描边约 1.8–1.85，线帽/线连接圆角风格与设计稿一致）。

### 座舱 4 个热点图标（4 个）

- 来源：设计稿 `.ac-ic-front/.ac-ic-heat/.ac-ic-vent/.ac-ic-rear` 的 128×128 透明蒙版（`styles.css` 中 base64 PNG mask，可直接还原）。
- 尺寸：`128×128px` 透明单色 PNG。
- 颜色/背景：纯黑 `#000000` 或纯白 `#FFFFFF` 单色，透明背景；代码里 template tint。
- 构图：保持内容居中与原比例，不要压扁成 24pt 正方形，不要裁掉有效像素，不要加底板。

## P0 清单（必须做，15 个）

| 文件名 | 设计稿来源 | 尺寸 | 用途 |
| --- | --- | --- | --- |
| `icon_window.png` | `index.html` `<symbol id="i-window">` | 72×72 | 首页车窗/门窗状态 |
| `icon_trunk.png` | `index.html` `<symbol id="i-trunk">` | 72×72 | 后备箱 |
| `icon_horn_seek.png` | `index.html` `<symbol id="i-horn">` | 72×72 | 鸣笛寻车 |
| `icon_window_close.png` | `index.html` `<symbol id="i-win-close">` | 72×72 | 车窗全关 |
| `icon_window_vent.png` | `index.html` `<symbol id="i-win-vent">` | 72×72 | 车窗通风 |
| `icon_window_open.png` | `index.html` `<symbol id="i-win-open">` | 72×72 | 车窗全开 |
| `icon_ac_front_defrost.png` | `styles.css` `.ac-ic-front`（128×128 mask） | 128×128 | 空调前除霜 |
| `icon_ac_rear_defrost.png` | `styles.css` `.ac-ic-rear`（128×128 mask） | 128×128 | 空调后除霜 |
| `icon_ac_seat_heat.png` | `styles.css` `.ac-ic-heat`（128×128 mask） | 128×128 | 座椅加热 |
| `icon_ac_seat_vent.png` | `styles.css` `.ac-ic-vent`（128×128 mask） | 128×128 | 座椅通风 |
| `icon_tire.png` | `index.html` `<symbol id="i-tire">` | 72×72 | 胎压/轮胎 |
| `icon_battery_12v.png` | `index.html` `<symbol id="i-battery12">` | 72×72 | 12V 小电瓶 |
| `icon_gauge.png` | `index.html` `<symbol id="i-gauge">` | 72×72 | 仪表/续航里程 |
| `icon_route.png` | `index.html` `<symbol id="i-route">` | 72×72 | 行程/路线 |
| `icon_bluetooth.png` | `index.html` `<symbol id="i-bluetooth">` | 72×72 | 蓝牙 |

## P1 清单（同一次一起做，15 个）

| 文件名 | 设计稿来源 | 尺寸 | 用途 |
| --- | --- | --- | --- |
| `icon_lock.png` | `index.html` `<symbol id="i-lock">` | 72×72 | 锁车 |
| `icon_unlock.png` | `index.html` `<symbol id="i-unlock">` | 72×72 | 解锁 |
| `icon_fan.png` | `index.html` `<symbol id="i-fan">` | 72×72 | 风扇/空调 |
| `icon_pin.png` | `index.html` `<symbol id="i-pin">` | 72×72 | 定位 |
| `icon_car_side.png` | `index.html` `<symbol id="i-car">`（viewBox 28×20） | 84×60 | 车辆侧视 |
| `icon_battery.png` | `index.html` `<symbol id="i-battery">` | 72×72 | 电池 |
| `icon_sun.png` | `index.html` `<symbol id="i-sun">` | 72×72 | 日间/晴天 |
| `icon_snow.png` | `index.html` `<symbol id="i-snow">` | 72×72 | 制冷/雪花 |
| `icon_power.png` | `index.html` `<symbol id="i-power">` | 72×72 | 电源 |
| `icon_bolt.png` | `index.html` `<symbol id="i-bolt">` | 72×72 | 充电/闪电 |
| `icon_alert.png` | `index.html` `<symbol id="i-alert">` | 72×72 | 告警 |
| `icon_logout.png` | `index.html` `<symbol id="i-logout">` | 72×72 | 退出登录 |
| `icon_bell.png` | `index.html` `<symbol id="i-bell">` | 72×72 | 通知 |
| `icon_spark.png` | `index.html` `<symbol id="i-spark">` | 72×72 | 智能/能量 |
| `icon_arrow_right.png` | `index.html` `<symbol id="i-arrow-right">` | 72×72 | 右箭头 |

## 第二批补齐清单（27 个，与第一批同规格一次做完）

第一批 30 个已交付（见 `docs/handoff/icon-deliverables/`，含 `_contact_sheet.png` 汇总图）。下面是剩余 27 个 SVG 图标，设计稿来源均为 `C:\Users\Admin\risingkey-design\index.html`，全部 viewBox `0 0 24 24`，统一输出 72×72 纯黑 `#000000`、透明背景 PNG。

| 文件名 | 设计稿来源 | 尺寸 | 用途 |
| --- | --- | --- | --- |
| `icon_refresh.png` | `<symbol id="i-refresh">` | 72×72 | 刷新（首页/车辆页/位置页） |
| `icon_moon.png` | `<symbol id="i-moon">` | 72×72 | 夜间模式/头像预设 |
| `icon_auto.png` | `<symbol id="i-auto">` | 72×72 | 跟随系统主题 |
| `icon_chevron.png` | `<symbol id="i-chevron">` | 72×72 | 右箭头/进入项（可旋转作返回） |
| `icon_chevron_down.png` | `<symbol id="i-chevron-down">` | 72×72 | 展开/收起 |
| `icon_close.png` | `<symbol id="i-close">` | 72×72 | 关闭/清除 |
| `icon_check.png` | `<symbol id="i-check">` | 72×72 | 选中/完成 |
| `icon_plus.png` | `<symbol id="i-plus">` | 72×72 | 温度加/添加时间/上传照片 |
| `icon_minus.png` | `<symbol id="i-minus">` | 72×72 | 温度减 |
| `icon_wifi_off.png` | `<symbol id="i-wifi-off">` | 72×72 | 离线提示 |
| `icon_wind.png` | `<symbol id="i-wind">` | 72×72 | 风量/通风 |
| `icon_defrost.png` | `<symbol id="i-defrost">` | 72×72 | 除霜 |
| `icon_front_defrost.png` | `<symbol id="i-front-defrost">` | 72×72 | 前挡除霜（线条版） |
| `icon_seat.png` | `<symbol id="i-seat">` | 72×72 | 座椅 |
| `icon_seat_heat.png` | `<symbol id="i-seat-heat">` | 72×72 | 座椅加热（线条版） |
| `icon_seat_vent.png` | `<symbol id="i-seat-vent">` | 72×72 | 座椅通风（线条版） |
| `icon_key.png` | `<symbol id="i-key">` | 72×72 | 数字钥匙/账号入口 |
| `icon_key_bold.png` | `<symbol id="i-key-bold">` | 72×72 | 数字钥匙粗线条版 |
| `icon_phone.png` | `<symbol id="i-phone">` | 72×72 | 手机号/设备 |
| `icon_shield.png` | `<symbol id="i-shield">` | 72×72 | 验证码/钥匙有效期 |
| `icon_thermo.png` | `<symbol id="i-thermo">` | 72×72 | 温度 |
| `icon_chart.png` | `<symbol id="i-chart">` | 72×72 | 行程统计 |
| `icon_ruler.png` | `<symbol id="i-ruler">` | 72×72 | 里程/距离 |
| `icon_info.png` | `<symbol id="i-info">` | 72×72 | 提示/说明 |
| `icon_calendar.png` | `<symbol id="i-calendar">` | 72×72 | 预约/日期 |
| `icon_clock.png` | `<symbol id="i-clock">` | 72×72 | 时间/记录 |
| `icon_user.png` | `<symbol id="i-user">` | 72×72 | 用户/登录 |

## 制作说明（给出图模型）

- 先看 HTML 原型渲染效果图 `docs/handoff/icon-deliverables/reference-preview/`（16 张，用户认可的视觉基线），再对照 `index.html` / `styles.css` 出图；图标形状、线条风格和视觉大小都要和这版效果一致。
- 普通图标可从 `C:\Users\Admin\risingkey-design\index.html` 的 `<symbol>` path 直接渲染或重绘；保持原图标语义和线条比例。
- 4 个 `ac-ic-*` 也可直接用 `C:\Users\Admin\risingkey-design\styles.css` 中对应 base64 蒙版还原为透明单色 PNG（不要带网页底色）。
- 不要改设计稿和 CarUI Swift 代码，只输出 PNG 到 `C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\`。
- 第一批 P0+P1 共 30 个（26 个 SVG 图标 + 4 个 `ac-ic-*` 蒙版）已完成并交付在 `docs/handoff/icon-deliverables/`，不要重做、不要覆盖。
- 第二批 27 个 SVG 图标一次补完，不分批；两批合计 57 个（53 个 SVG 图标 + 4 个座舱蒙版）。

## 验收清单

- [ ] 30 个文件名齐全（P0 15 个 + P1 15 个），文件名与本单完全一致。
- [ ] 尺寸正确：普通图标 72×72；`icon_car_side.png` 为 84×60；4 个 `ac-ic-*` 为 128×128。
- [ ] 透明通道正常，背景透明，无白底/黑底矩形。
- [ ] 无圆形底、按钮底、阴影、渐变、文字、水印。
- [ ] 单色图标本体清晰，线条不糊、不缺边、不被裁切。
- [ ] 4 个座舱热点图标内容居中、比例正确，没有被压扁成正方形。
- [ ] 可选：提供一张 `_contact_sheet.png` 汇总图（便于人工快速检查）。
- [ ] 完成后列出实际输出文件清单，并说明缺失项（如有）。

### 第二批验收（27 个 SVG 图标）

- [ ] 27 个新文件齐全：`icon_refresh.png`、`icon_moon.png`、`icon_auto.png`、`icon_chevron.png`、`icon_chevron_down.png`、`icon_close.png`、`icon_check.png`、`icon_plus.png`、`icon_minus.png`、`icon_wifi_off.png`、`icon_wind.png`、`icon_defrost.png`、`icon_front_defrost.png`、`icon_seat.png`、`icon_seat_heat.png`、`icon_seat_vent.png`、`icon_key.png`、`icon_key_bold.png`、`icon_phone.png`、`icon_shield.png`、`icon_thermo.png`、`icon_chart.png`、`icon_ruler.png`、`icon_info.png`、`icon_calendar.png`、`icon_clock.png`、`icon_user.png`，文件名与本单完全一致。
- [ ] 全部为 72×72 像素。
- [ ] 纯黑 `#000000`、透明背景，无白底/黑底矩形。
- [ ] 只图标本体：无底板/圆形底、无阴影、无渐变、无文字/水印。
- [ ] 与第一批黑色成品风格一致：描边粗细、视觉大小对齐，可对照 `docs/handoff/icon-deliverables/_contact_sheet.png` 与 `icon_window.png` 等已交付 PNG。
- [ ] 制作过程中没有覆盖第一批 30 个文件（`icon_*.png` 中第一批的 30 个 + 4 个 `ac-ic-*`）。

## 可直接转发给另一个模型的提示词

```text
你是图标导出执行模型。请一次性完成前端 30 个自定义图标的 PNG 制作，不分批，不改任何代码/设计稿。

【项目与路径】
- GitHub：https://github.com/Saltfish-code/risingkey-ios
- 本机主工作区：C:\Users\Admin\risingkey-ios-carkey
- 设计稿源（只读）：C:\Users\Admin\risingkey-design
  - SVG symbol：C:\Users\Admin\risingkey-design\index.html（查找 <symbol id="i-...">）
  - 座舱热点 mask：C:\Users\Admin\risingkey-design\styles.css（.ac-ic-front/.ac-ic-heat/.ac-ic-vent/.ac-ic-rear，128×128 透明 PNG base64 mask）
- 输出目录（只在这里放 PNG）：C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\
- 参考效果图（先看，用户认可的 HTML 版视觉基线）：C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\reference-preview\
  - 16 张 PNG：01_control_dark、02_control_light、03_control_light_winter、04_vehicle_status_light、05_vehicle_trips_dark、06_key_sheet_dark、07_ac_page_light、07b_travel_list_light、07c_travel_detail_light、07d_ac_page_dark、08_tire_sheet_light、09_location_sheet_light、10_account_light、11_alert_modal_dark、12_overview_light、13_overview_dark
  - 可交互 HTML：C:\Users\Admin\risingkey-ios-carkey\docs\frontend-prototype\index.html 和 preview-gallery.html
  - 图标形状、线条风格、视觉大小都要和这版效果图一致。

【统一规格】
- 普通图标：72×72px 透明 PNG（对应 24pt @3x，SVG viewBox 24 导出）。
- 例外：icon_car_side.png 对应 i-car（viewBox 28×20），导出 84×60px，保持比例。
- 座舱 4 个热点图标：128×128px 透明 PNG，保持内容居中与比例，不要压扁成 24pt 正方形。
- 颜色：纯黑 #000000 或纯白 #FFFFFF 单色（整批一致），透明背景。代码里会 template tint，不需要日夜两套。
- 只导图标本体：不要圆形底/按钮底/阴影/渐变/文字/水印。
- 风格：按设计稿原 SVG 路径/蒙版比例导出，线条风格与设计稿一致（多数描边约 1.8–1.85）。

【必须一次性导出 30 个文件】
P0（15个）：
1. icon_window.png <- i-window（首页车窗/门窗状态，72×72）
2. icon_trunk.png <- i-trunk（后备箱，72×72）
3. icon_horn_seek.png <- i-horn（鸣笛寻车，72×72）
4. icon_window_close.png <- i-win-close（车窗全关，72×72）
5. icon_window_vent.png <- i-win-vent（车窗通风，72×72）
6. icon_window_open.png <- i-win-open（车窗全开，72×72）
7. icon_ac_front_defrost.png <- ac-ic-front（空调前除霜，128×128）
8. icon_ac_rear_defrost.png <- ac-ic-rear（空调后除霜，128×128）
9. icon_ac_seat_heat.png <- ac-ic-heat（座椅加热，128×128）
10. icon_ac_seat_vent.png <- ac-ic-vent（座椅通风，128×128）
11. icon_tire.png <- i-tire（胎压/轮胎，72×72）
12. icon_battery_12v.png <- i-battery12（12V 小电瓶，72×72）
13. icon_gauge.png <- i-gauge（仪表/续航里程，72×72）
14. icon_route.png <- i-route（行程/路线，72×72）
15. icon_bluetooth.png <- i-bluetooth（蓝牙，72×72）

P1（15个，同一次一起做）：
16. icon_lock.png <- i-lock（锁车，72×72）
17. icon_unlock.png <- i-unlock（解锁，72×72）
18. icon_fan.png <- i-fan（风扇/空调，72×72）
19. icon_pin.png <- i-pin（定位，72×72）
20. icon_car_side.png <- i-car（车辆侧视，84×60，viewBox 28×20）
21. icon_battery.png <- i-battery（电池，72×72）
22. icon_sun.png <- i-sun（日间/晴天，72×72）
23. icon_snow.png <- i-snow（制冷/雪花，72×72）
24. icon_power.png <- i-power（电源，72×72）
25. icon_bolt.png <- i-bolt（充电/闪电，72×72）
26. icon_alert.png <- i-alert（告警，72×72）
27. icon_logout.png <- i-logout（退出登录，72×72）
28. icon_bell.png <- i-bell（通知，72×72）
29. icon_spark.png <- i-spark（智能/能量，72×72）
30. icon_arrow_right.png <- i-arrow-right（右箭头，72×72）

【做法约束】
- 先看参考效果图目录 reference-preview 的 16 张 PNG（以及 docs/frontend-prototype/index.html），照 HTML 版效果对齐图标。
- 普通图标可从 index.html 的 <symbol> path 直接渲染或重绘。
- 4 个 ac-ic-* 可直接用 styles.css 中对应 base64 蒙版还原。
- 不要改设计稿，不要改 CarUI Swift 代码，不要改其他资源/配置。
- 只输出 PNG 到 C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\。

【验收】
- 30 个文件名齐全、尺寸正确、透明通道正常、无底色/圆圈/文字/阴影。
- 可选输出 _contact_sheet.png 汇总图。
- 完成后回复：实际输出文件清单、每个文件尺寸、缺失项说明（如无缺失请明确写“无”）。
```

---

# ⚠ 第二批专用提示词（只补 27 个，先看这一节）

> 上面是第一批的原始提示词，仅供留档。**当前只需要做第二批 27 个 SVG 图标**，请直接用下面这段转发。

## 第二批可直接转发提示词（补齐 27 个）

```text
你是图标导出执行模型。第一批 30 个图标已经交付完成，本次只补第二批 27 个 SVG 图标。一次性做完，不分批；只输出 PNG，不改任何代码/设计稿，不覆盖第一批 30 个成品。

【项目与路径】
- 项目工作区：C:\Users\Admin\risingkey-ios-carkey
- 本清单文档：C:\Users\Admin\risingkey-ios-carkey\docs\handoff\RK-CAR-009-图标资源制作清单.md
- 设计稿源（只读，不要修改）：
  - SVG sprite：C:\Users\Admin\risingkey-design\index.html（查找 <symbol id="i-...">）
  - 样式：C:\Users\Admin\risingkey-design\styles.css（只读参考；第二批不用做 ac-ic-*）
- 输出目录（只在这里放 PNG）：C:\Users\Admin\risingkey-ios-carkey\docs\handoff\icon-deliverables\

【已有第一批，不要重做】
- 目录里已有第一批 30 个成品：26 个 icon_*.png（SVG 图标）+ 4 个 icon_ac_*.png（座舱热点蒙版），另有汇总图 _contact_sheet.png。
- 先看 _contact_sheet.png 和已经交付的 icon_window.png、icon_lock.png 等现存 PNG，把新图标的纯黑 #000000、描边粗细、线帽/连接、视觉大小、透明底对齐成同一套风格。
- 不要覆盖、不要重做、不要删除这 30 个文件。

【统一规格（第二批）】
- 尺寸：72×72px（全部是 viewBox 0 0 24 24，无 84×60 例外）。
- 颜色：纯黑 #000000，单色；透明背景。
- 渲染：按 index.html 中对应 <symbol> 的原 stroke-width（大多 1.8–1.85，个别 2.1/2.2/2.6，以设计稿为准）和路径渲染或重绘，线帽/线连接保持圆角，保持原图标语义与线条比例。
- 只导图标本体：不要底板、圆形底、按钮底、阴影、渐变、外发光、文字、水印。
- 代码里会 template tint 着色，不需要日夜两套。

【必须补齐的 27 个文件（文件名 <- symbol id）】
1. icon_refresh.png <- i-refresh（刷新：首页/车辆页/位置页）
2. icon_moon.png <- i-moon（夜间模式/头像预设）
3. icon_auto.png <- i-auto（跟随系统主题）
4. icon_chevron.png <- i-chevron（右箭头/进入项，可旋转作返回）
5. icon_chevron_down.png <- i-chevron-down（展开/收起）
6. icon_close.png <- i-close（关闭/清除）
7. icon_check.png <- i-check（选中/完成）
8. icon_plus.png <- i-plus（温度加/添加时间/上传照片）
9. icon_minus.png <- i-minus（温度减）
10. icon_wifi_off.png <- i-wifi-off（离线提示）
11. icon_wind.png <- i-wind（风量/通风）
12. icon_defrost.png <- i-defrost（除霜）
13. icon_front_defrost.png <- i-front-defrost（前挡除霜，线条版）
14. icon_seat.png <- i-seat（座椅）
15. icon_seat_heat.png <- i-seat-heat（座椅加热，线条版）
16. icon_seat_vent.png <- i-seat-vent（座椅通风，线条版）
17. icon_key.png <- i-key（数字钥匙/账号入口）
18. icon_key_bold.png <- i-key-bold（数字钥匙粗线条版）
19. icon_phone.png <- i-phone（手机号/设备）
20. icon_shield.png <- i-shield（验证码/钥匙有效期）
21. icon_thermo.png <- i-thermo（温度）
22. icon_chart.png <- i-chart（行程统计）
23. icon_ruler.png <- i-ruler（里程/距离）
24. icon_info.png <- i-info（提示/说明）
25. icon_calendar.png <- i-calendar（预约/日期）
26. icon_clock.png <- i-clock（时间/记录）
27. icon_user.png <- i-user（用户/登录）

【约束】
- 不改代码、不改设计稿、不改任何 Swift/资源/配置，只把 PNG 输出到上面的输出目录。
- 不覆盖第一批 30 个文件，只新增上面 27 个。
- 27 个一次做完，不分批。
- 可选：输出 _contact_sheet_2.png 只放第二批 27 个；或把 _contact_sheet.png 更新为全部 57 个（更新前先确认不丢第一批信息）。

【验收】
- 27 个文件名齐全、文件名与列表完全一致。
- 每个 72×72、纯黑 #000000、透明背景。
- 无底板/圆形底/阴影/文字，线条不糊、不缺边、不被裁切。
- 与第一批黑色成品风格一致（对照 _contact_sheet.png 与 icon_window.png 等已交付 PNG 的线条粗细、视觉大小）。
- 完成后回复：实际输出文件清单（27 个）、每个文件尺寸、缺失项说明（无缺失请明确写“无”）。
```
