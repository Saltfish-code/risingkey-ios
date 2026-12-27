# 合并预检 · 2026-12-27

**文本冲突风险低。** 以远端 main 的 78a8fbf 和 codex/work 的 bef6cd5 为快照（本次报告和测试提交前）。共同祖先为 dba0ee1。两侧相对祖先分别领先 20 和 1 个提交，修改 11 和 7 个路径，交集为空。未切换、合并或写入 main。

- codex/work 修改 Approach、FieldGuide、FieldHub、R7View、RoadTrial 和两份对应测试，涉及 BLE 回放与口袋校准。
- main 修改账号会话、BLE 客户端与握手、应用入口、工程版本、测试及文档。本次新增的预检报告、组件检查及预构建测试路径也不在 main 的变更集中。

## 复核方法

从仓库根目录运行。用临时对象目录隔离模拟合并结果，最后一条命令退出码为 0，仅输出树 ID。

```bash
git rev-list --left-right --count 78a8fbf...bef6cd5
base=$(git merge-base 78a8fbf bef6cd5)
comm -12 <(git diff --name-only "$base" 78a8fbf | sort) <(git diff --name-only "$base" bef6cd5 | sort)
GIT_OBJECT_DIRECTORY=$(mktemp -d) GIT_ALTERNATE_OBJECT_DIRECTORIES="$PWD/.git/objects" \
  git merge-tree --write-tree --name-only 78a8fbf bef6cd5
```

## 合并前仍需验证

1. BLE 客户端与回放策略分属两侧。用离线样本复跑 ScanPolicyChecks 和 FieldGuideChecks，核对阈值比较与校准提示。文本模拟无法验证事件时序。
2. 保留 main 中应用与扩展一致的 0.39（49）版本。用 Xcode 构建两个目标，核对车况未知占位、预览链接，以及锁屏和灵动岛的中断、过期和到时显示。
3. 任一分支更新后，替换上述提交重新检查。此结果不代表已通过构建或真机验证。
