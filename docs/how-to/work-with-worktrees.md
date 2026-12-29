# 如何用 worktree 开展一个任务

> 本页是**实操步骤**。分支类型、目录与命名规则、提交信息格式、暂存纪律和合并策略的唯一权威来源是 [git-workflow.md](../reference/git-workflow.md)；脚本参数与退出码见 [scripts.md](../reference/scripts.md)。

不要在 `main` 上直接开发：`scripts/preflight.sh` 会拒绝在 `main` 上运行。

## 1. 创建并进入 worktree

在仓库根目录执行，分支名与目录名按 [git-workflow.md](../reference/git-workflow.md) 第 1、2 节确定：

```bash
git worktree add .worktrees/feat-export-password -b feat/export-password
cd .worktrees/feat-export-password
```

## 2. 开发与提交

```bash
# 编辑具体文件后，逐个暂存（禁止 git add . / git add -A）
git add hermes-android/presentation/src/main/java/com/hermes/presentation/viewmodel/ExportImportViewModel.kt
git add docs/reference/logging-spec.md

./scripts/preflight.sh
git commit -m "feat(export): require password confirmation before exporting"
```

> worktree 不包含被 `.gitignore` 忽略的 `hermes-android/local.properties`；若未设置 `ANDROID_HOME` / `ANDROID_SDK_ROOT`，Gradle 会报 `SDK location not found`。在 shell 中导出 `ANDROID_HOME` 指向本机 Android SDK 后再运行 `preflight.sh` / `gate.sh`（不要提交 `local.properties`）。

提交标题须为 English Conventional Commits，细节与正反例见 [git-workflow.md](../reference/git-workflow.md) 第 3、4 节；推送与提 PR：

```bash
git push -u origin feat/export-password
# 在托管平台创建 PR，标题同样为 English Conventional Commits，并以 Squash Merge 合入 main
```

## 3. 合并后立即清理

```bash
# 回到主仓库目录
cd ../..

git worktree remove .worktrees/feat-export-password
git worktree prune
git branch -d feat/export-password
git push origin --delete feat/export-password
```

清理完成意味着 worktree 目录、worktree 管理记录与已合并本地/远端分支都已移除。需要并行开展多个任务时，对每个任务重复上述流程，各自使用独立的 `.worktrees/<branch-slug>`。
