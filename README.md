# iOS 验证版（无 Mac 构建）

本目录是完整 Swift 源码，通过 `project.yml` + `.github/workflows/build-ios.yml` 在 GitHub 的 macOS runner 上编译出未签名 IPA，再用 Windows 上的 Sideloadly 装到 iPhone 17。详细步骤见 `docs/02-无Mac构建与安装.md`。

## 文件

| 文件 | 作用 |
| --- | --- |
| `KeyPresenceApp.swift` | 界面、登录/查询/白盒初始化流程、Live Activity |
| `RisingKeyAPI.swift` | CAPI 请求头/签名、短信登录、白盒初始化、queryKey/downloadKey/timeSync、作者后台签名请求 |
| `CryptoUtils.swift` | AES-128-CBC、HMAC-SHA256、MD5、rk-enc-v1 加密与签名 |
| `NativeConfig.swift` | 从 `libnkcore.so` 静态解出的 9 个客户端凭据 |
| `BlePresenceScanner.swift` | 后台 BLE 扫描，按车广播 Complete Local Name 后 12 位识别车辆 |
| `WhiteboxBridge.swift` | 白盒引擎协议与占位实现 |

## 首次在 iPhone 上的验证顺序

1. 点「开始验证」，锁屏走近车，看 Live Activity / 日志能否扫到车广播；记下广播名后 12 位填进「车广播名后 12 位」
2. 填手机号和短信验证码，点「短信登录」，再点「token 交换」；日志里看 CAPI 是否接受这套请求头和签名
3. 填 VIN，点「查询钥匙」——这是判断能不能复用你已有激活的关键一步
4. 点「白盒初始化」，看 `car/btk/whiteBoxInitalize` 是否给 iOS 返回 `WhiteResponse`
5. 若 `queryKey` 返回了 `keyId`，再试「下载钥匙」「时间同步」

## 还没完成的部分

`WhiteboxBridge.swift` 是占位实现。要真正完成 ICCE 蓝牙握手并解锁车门，还需把三个原生白盒库（bangcle wbsk / 鼎翔 DXWhiteBox / LibTomCrypt RSA 白盒变换）用 Swift/C 复刻，再实现 `BleAuthManager` 的 TLV 认证报文。在此之前本 App 只做网络协议验证和后台蓝牙扫描，不会连车、不会下发车控指令。
