# Windows 安装到 iPhone 17

## 1. 准备

- 在 Windows 浏览器登录 GitHub，打开 [Build iOS (unsigned)](https://github.com/Saltfish-code/risingkey-ios/actions/workflows/build-ios.yml)。选择 main 对应的绿色成功记录，在底部 Artifacts 下载 KeyPresence-ipa。只解压外层 ZIP，得到 KeyPresence.ipa。下载失效时可在 Actions 用 Run workflow 重新构建 main。
- 从 [Sideloadly 官网](https://sideloadly.io/) 下载 Windows 版。按官网当前要求安装兼容的 Apple 设备驱动、iTunes 和所需 iCloud 组件。若现有安装可识别手机，先保留它。准备可传输数据的 USB 线和自己的 Apple 账号。Sideloadly 是第三方软件，核对来源后自行决定是否输入账号。
- 不需要 Mac 或在 Windows 本地编译。免费个人签名一般有效 7 天，有应用和 App ID 配额，扩展也需要签名。不要删除旧版来续签，先导出报告，再用同一账号、同一应用标识覆盖安装。不要假设重签一定保留数据。

## 2. 签名安装

1. USB 连接并解锁 iPhone，点「信任此电脑」，按提示输入手机密码。确认电脑上的 Apple 设备管理软件能看到手机。
2. 打开 Sideloadly，iDevice 选择自己的 iPhone，拖入 KeyPresence.ipa。使用 Apple ID 签名，保留扩展。若出现移除扩展的选项，不要选移除，否则实时活动无法展示。
3. 填自己的 Apple 账号，点 Start，按软件提示在本机完成验证，等待 Done。不要把密码或验证码发给他人。
4. 如系统要求，进入「设置 → 隐私与安全性 → 开发者模式」，开启并重启，解锁后再次确认。首次安装前可能不显示这个开关。
5. 进入「设置 → 通用 → VPN 与设备管理」，找到自己的开发者应用，按提示信任并验证，保持联网。菜单名称随系统语言可能不同。
6. 打开「无感验证」，核对首页为「蓝牙共存测试」0.11。到「设置 → 蓝牙」开启蓝牙，允许 App 蓝牙访问。若系统提供实时活动开关，在「设置 → App → 无感验证」允许实时活动。按[现场清单](03-真机测试与反馈.md)先做室内检查。

## 遇到问题

| 现象 | 先检查 |
| --- | --- |
| iDevice 空白 | 解锁、信任、更换数据线或 USB 口，检查 Apple 驱动 |
| 安装失败 | 记录 Sideloadly 版本、失败阶段和错误码。若指向扩展、证书或配额，保留相关错误文字，遮掉账号、设备和签名标识 |
| 无法打开 | 检查开发者模式、网络、信任和签名有效期 |
| 无锁屏卡片 | 核对签名时是否保留扩展、系统是否允许实时活动，记录 App 启动活动的日志。卡片显示与后台收到广播分开判断 |
| 无蓝牙权限 | 在「隐私与安全性 → 蓝牙」重新允许，回 App 停止再开始 |

## 维护

[工作流](../.github/workflows/build-ios.yml) 在 main 推送或手动触发时生成工程并构建。失败时先看对应 run 的自动 Issue，再查完整 job 日志；脚本错误可能只在日志里显示。成功产物默认保留 30 天。
