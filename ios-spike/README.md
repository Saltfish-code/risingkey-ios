# 无感验证 0.11 · 源码索引

[项目状态](../README.md) · [安装](../docs/02-无Mac构建与安装.md) · [现场测试](../docs/03-真机测试与反馈.md)

| 文件 | 职责 |
| --- | --- |
| Watch.swift / WatchPanel.swift | 连续趋势计数、手动保护、断流与冷却 |
| ParkingLocation.swift / ParkingPolicy.swift / ParkingPanel.swift | 位置权限、步行对照、本机停车点和围栏 |
| R7View.swift / R7Session.swift / Coexistence.swift | 首页被动观察、手动分组、匿名统计、报告与趋势回放 |
| KeyPresenceApp.swift | 扫描生命周期、登录入口、实时活动、后台统计与报告归档 |
| FieldTestView.swift / SignalSample.swift | 三档标定界面、20 秒采样和中位数 |
| Approach.swift / ApproachView.swift | 阈值、趋势防抖、单次连接开关、现场引导 |
| ScanPolicy.swift / BlePresenceScanner.swift | 后缀规则、过期判断、CoreBluetooth 扫描 |
| IccdBleClient.swift | 手动连接、订阅与断开。通知可用不等于认证通过 |
| RisingKeyAPI.swift / WhiteboxBridge.swift | 网络请求及尚未接入的白盒引擎接口 |
| ../Shared / ../PresenceWidget | 主程序与实时活动扩展共享的状态、锁屏界面 |

构建前运行 [Swift 规则检查](../Tests/ScanPolicyChecks.swift)。这些检查只覆盖纯逻辑。打包、重签、系统回调及车辆交互需单独验证。工程由 XcodeGen 生成，改权限或版本时同步检查 project.yml 的两个 target。
