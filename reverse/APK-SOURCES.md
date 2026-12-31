# 逆向参考 APK 来源

这两个 APK 只用于本项目反编译、接口对照和行为核对，不是 RisingKey 的安装包，也不会打进 App。

## 文件与校验

| 应用 | 包名 | 版本 | 大小（字节） | 资产文件名 | SHA-256 |
|---|---|---|---|---|---|
| 凡凡车控 | `com.risingkey.app` | 1.3.5 | 44,751,461 | `fanfan-carcontrol-1.3.5.apk` | `f8e7b56ca9fbd3801f792e239d724e3f895526b3e88e7d4d1a0e9dd006aa7b6f` |
| 飞凡官方 App | `com.saicmotor.r` | 4.3.2 | 249,804,500 | `feifan-official-4.3.2.apk` | `775ed7903ed0551870b8ade83aa6829898c8d39bf9c2a8ee71ecb65694a74ff5` |

## 存放位置

- GitHub Release 资产（公开仓库，可直接下载，不需要登录）：
  <https://github.com/Saltfish-code/risingkey-ios/releases/tag/reference-apks>
- 本机副本（已加入 `.gitignore`，不进入 Git 历史）：
  - `reverse/apk/fanfan-carcontrol-1.3.5.apk`
  - `reverse/apk/feifan-official-4.3.2.apk`
- 官方 APK 原始下载位置：`C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\feifan-official.apk`；凡凡车控原始位置：`C:\Users\Admin\Desktop\凡凡车控v1.3.5.apk.1.1.1`。

为什么放 Release：官方 APK 约 250 MB，超过 GitHub 单文件 100 MB 限制；凡凡车控一并放在同一个 Release 便于查找。

## 已反编译的对应代码

- 凡凡车控：`reverse/` 顶层 Java 文件、`reverse/fanzi/`、`reverse/models/`、`reverse/json/`（车控、无感、钥匙流程等）。
- 官方 App 与接口：`reverse/extra/`（`CapiApiService.java`、`TspApiService.java`、`reverse/extra/models/` 等）以及 `reverse/` 中标注官方来源的文件。
- 结论与字段线索：`docs/05-远程车控第二阶段计划.md`、`docs/06-其他功能接口与数据模型.md`、`docs/07-远程指令字段线索.md`、`docs/08-官方客户端对照与账号登录链.md`、`docs/13-远程指令层状态.md`。

## 注意

- 仓库是公开仓库；这些 APK 可能受原厂版权约束，仅作个人研究对照，不要转到无关仓库或用于分发。
- 不要往仓库或文档里放账号、密码、VIN、设备 UUID、密钥、抓包令牌或带个人信息的截图。
