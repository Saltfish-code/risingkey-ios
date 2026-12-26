# BLE field data 2026-12-26 19:13 (via collaborator Muse, user-authorized)

飞凡 R7 2024 · 0.12 · iOS 26.2.1 · 官方状态由用户标记
锁屏往返 145 秒 · 共 106 次回调，匿名 3 · 带服务列表 106 次 · 存在整段无回调
目标有效信号：首次 +0s，恢复 +131s（缺 121 秒），末次 +145s · 中位 -77.0 dBm
地库手持参考：靠近 ≥ -65.8 · 远离 ≤ -70.8 dBm
后台有效 25 个秒格；每15秒回调 [32,0,0,0,0,0,0,0,15,59]
RSSI 序列(dBm): +0 -59, +1 -77, +2 -71, +3 -69, +4 -74, +5 -82, +6 -79,
+7 -86, +8 -82, +9 -82, (gap) +131 -83, +132 -94, +133 -81, +134 -78,
+135 -82, +136 -84, +137 -75, +138 -68, +139 -68, +140 -72, +141 -83,
+142 -63, +143 -57, +144 -58, +145 -64
+5s 确认远处，+136s 确认远处，+145s 模拟解锁候选；间隔达15秒重置方向。
最长空窗约122.1s。仅模拟，未发车控请求，官方钥匙认证/车锁状态未知。

## Key observations for implementation
- Background BLE callbacks stop entirely for ~121s mid-walk (iOS suspension),
  resume only near return. Passive unlock cannot rely on continuous
  background scanning alone; Live Activity / connection-based wake needed.
- RSSI near car at return: -57..-64 dBm, crosses -65.8 approach threshold
  only in last ~4s. Departure confirmed at +5s already.
- Direction reset after 15s gap works as designed.
