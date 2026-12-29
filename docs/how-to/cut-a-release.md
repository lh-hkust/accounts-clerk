# 如何发布一个版本

> 本页只包含**发版操作步骤**。是否可以发版、版本号如何递增、哪些情况必须人类拍板，一律以 [release-policy.md](../reference/release-policy.md) 为准；分支、提交与合并规则见 [git-workflow.md](../reference/git-workflow.md)；脚本参数与退出码见 [scripts.md](../reference/scripts.md)。

**不可逆约束：tag 只在发布时打，打完不可改写、不可删除、不可强推。** 发版前如发现错误，先修正再打 tag；tag 推送后发现问题只能发新的 PATCH 版本。

## 1. 机械判定与门禁

在干净的主仓库工作区确认目标版本 `X.Y.Z` 满足 [release-policy.md](../reference/release-policy.md) 第 2 节的全部触发、阻断与人类拍板条件，然后运行：

```bash
./scripts/release-check.sh
./scripts/gate.sh --release
```

两者都必须返回 `0`。`release-check.sh` 只做判定，不会自动打 tag 或修改仓库；`gate.sh --release` 额外要求工作树干净并校验发布前置条件。

## 2. 更新 CHANGELOG 并合入发布提交

按 [release-policy.md](../reference/release-policy.md) 第 3 节把 `CHANGELOG.md` 的 `## [Unreleased]` 归档为 `## [X.Y.Z] - YYYY-MM-DD`，并重建空的 `## [Unreleased]`。在独立 worktree 中逐个暂存文件、按 English Conventional Commits 提交，经 Squash Merge 合入 `main`，使 `main` HEAD 成为发布提交：

```bash
git add CHANGELOG.md
./scripts/preflight.sh
git commit -m "chore(release): prepare vX.Y.Z"
# 提 PR 并以 Squash Merge 合入 main，随后清理 worktree（见 work-with-worktrees.md）
```

## 3. 在 main 的发布提交上打 annotated tag

```bash
git checkout main
git pull --ff-only origin main
git tag -a vX.Y.Z -m "Release vX.Y.Z" -m "See CHANGELOG.md for details."
```

打 tag 前先用 `git tag -l "vX.Y.Z"` 确认该 tag 不存在；annotated tag 必须附发布说明，禁止使用不带 `-a` 的轻量 tag，也禁止 `merged/`、`phase/`、`review/` 一类过程标签。`.github/workflows/release.yml` 只由 tag 推送触发，不会在 `main` 推送时自动建 tag，因此 tag 只能由本步骤人工/受控创建。

## 4. 推送 main 与 tag

```bash
git push origin main
git push origin vX.Y.Z
```

先推送 `main` 发布提交，再推送 annotated tag。推送后不得使用 `git tag -f`、`git push --force` 或删除远端 tag 来修正。

## 5. 确认 CI 构建与产物上传

推送 `vX.Y.Z` tag 后，`.github/workflows/release.yml` 由 tag 触发：校验 tag 格式与 `CHANGELOG.md` 对应版本段，注入 `VERSION_NAME` 与 `VERSION_CODE`，执行 `assembleDebug`、`test`、`assembleRelease`，把 APK 上传为 `release-apks` artifact，并在 `release` job 中创建 GitHub Release 与上传 APK。在 Actions 页面确认该次运行全绿、`release-apks` 与 GitHub Release 均包含 `arm64-v8a` 和 `x86` APK。本地需要复现构建时运行 `scripts/build-local.sh`（Windows 用 `scripts/build-local.cmd`，见 [scripts.md](../reference/scripts.md)）。
