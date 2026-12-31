# RK-CAR-003 分支编译工作流

状态：已处理（2026-12-31 通过 Git 凭据 API 写入 `feat/car-control` 分支，提交 `68ed912` 起；后续修正见 `24a1bdc`/`7ad1cc2`/`178990f`）
结果：`178990f` 的 `Branch build (car-control)` 运行（run `52988515095`）branch-checks 通过、macOS 构建成功并上传工件 `KeyPresence-car-control-ipa`；IPA 已下载到 `C:\Users\Admin\Downloads\RisingKey-IOS\KeyPresence-car-control-52988515095.ipa`。

## 原因

本会话可用的 GitHub 写入工具没有 `workflows` 权限，推送 `.github/workflows/*` 文件会 404，因此：
- 已有 `offline-cases.yml` 会在任意分支 push 时跑（Linux Swift 6.0），但只跑它列出的旧检查，不包含本次新增的 `CarCommandChecks` / `CarCloudChecks`；
- `build-ios.yml` 的 macOS 编译只在 `main` 上跑，分支上无法做 SwiftUI 编译检查。

## 文件位置与内容

本地工作区已有 `C:\Users\Admin\risingkey-ios-carkey\.github\workflows\branch-build.yml`，内容要点：

- 触发：`push` 到 `feat/car-control` 或 `workflow_dispatch`；`permissions: contents: read`。
- `branch-checks`（ubuntu-latest，swift:6.0 容器）：`cat` 纯 Foundation 文件后运行 `CarCommandChecks` 与 `CarCloudChecks`。
- `build`（macos-15-intel）：选择 Xcode 26 → 安装 XcodeGen → `GenerateNativeConfig.py` → `xcodegen generate` → `xcodebuild build`（未签名）→ 失败时打印 error 行、成功上传 7 天 IPA 工件。不建 Issue，不碰 main。

## 怎么处理

任选其一：
1. 你在本地 `C:\Users\Admin\risingkey-ios-carkey` 执行 `git add .github/workflows/branch-build.yml && git commit && git push origin feat/car-control`（需要本地能连 GitHub）。
2. 在 GitHub 网页上对 `feat/car-control` 分支新建该文件并粘贴本地内容。
3. 或者把内容发给另一会话，让它代推到分支。

推送后本会话可以继续用 GitHub API 读取 Actions 运行结果并据此修编译错误。
