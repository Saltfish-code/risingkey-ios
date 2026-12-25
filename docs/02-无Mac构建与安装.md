# 没有 Mac 怎么把 iOS 验证版装到 iPhone 17

整条链路不需要 Mac，也不需要付费开发者账号：

```
Windows 写代码 → GitHub Actions 的 macOS 机器编译出未签名 .ipa
→ Windows 上 Sideloadly 用免费 Apple ID 签名 → USB 装到 iPhone
```

## 现在就能做、连构建都不用的一步

在 iPhone 上装一个免费的 BLE 扫描工具（nRF Connect for Mobile 或 LightBlue），走到车旁，看车广播的 Complete Local Name 是什么，记下名字和 RSSI。这一步能直接确认车广播的后 12 位字符是不是 VIN/MAC 后缀，跟安卓端 `TargetAdvertisement` 的分析对不对得上。

## 编译并安装自己的验证 App

需要：GitHub 账号、免费 Apple ID、Windows 上装 iTunes 或 Apple Devices（提供 USB 驱动）、Sideloadly（sideloadly.io）。

1. 在 GitHub 新建一个**公开**仓库（公开仓库用 macOS runner 不扣分钟数）。
2. 把 `C:\Users\Admin\risingkey-ios` 里的东西推上去：
   ```
   cd C:\Users\Admin\risingkey-ios
   git init
   git add -A
   git commit -m "ios ble presence spike"
   git branch -M main
   git remote add origin https://github.com/你的用户名/仓库名.git
   git push -u main
   ```
3. 打开仓库 → Actions → `Build iOS (unsigned)`，等编译完成，下载 `KeyPresence-ipa` 产物，解压得到 `KeyPresence.ipa`。
4. iPhone 用线连 Windows，解锁并点「信任此电脑」。打开 Sideloadly，拖入 `KeyPresence.ipa`，填 Apple ID，点 Start。
5. 首次打开前在 iPhone 上设置：设置 → 隐私与安全性 → 开发者模式 → 开启并重启；设置 → 通用 → VPN 与设备管理器 → 点你的 Apple ID → 信任。

## 免费签名的限制

- 每 7 天需要用 Sideloadly 重新签一次，重新签不会清掉 App 内数据。
- 同一时刻最多装 3 个侧载 App。
- 推送、iCloud 等付费能力用不了；本验证版需要的后台蓝牙（bluetooth-central）和 Live Activity 不依赖这些能力。
- 不想每 7 天重签，可以买 Apple Developer Program（$99/年），或改用 TestFlight。

## 文件说明

- `project.yml`：XcodeGen 工程描述，避免手写 `project.pbxproj`
- `.github/workflows/build-ios.yml`：云端编译并产出未签名 IPA
- `ios-spike/`：SwiftUI + CoreBluetooth + ActivityKit 验证代码
