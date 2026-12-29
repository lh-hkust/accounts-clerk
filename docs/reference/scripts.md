# Hermes - 仓库脚本契约

> **脚本契约唯一权威来源（SSOT）**：6 个治理脚本的用途、参数、退出码与运行时机。
> 各规范正文不在本页重复：Git 纪律见 [git-workflow.md](git-workflow.md)，版本判定见 [release-policy.md](release-policy.md)，依赖规则见 [dependency-governance.md](dependency-governance.md)，操作步骤见 [getting-started.md](../tutorials/getting-started.md)、[work-with-worktrees.md](../how-to/work-with-worktrees.md)、[cut-a-release.md](../how-to/cut-a-release.md)。

## 1. 执行约定

- 从仓库根目录运行 `./scripts/<name>.sh`（Git Bash / Linux / macOS）。Windows 本地构建使用 `scripts/build-local.cmd`；其余 `.sh` 脚本在 Git Bash 中运行。
- 退出码统一约定：`0` = 通过；`1` = 检查失败或违反约束；参数错误以非零退出。所有脚本只做检查或准备，不替代规范判定。
- **`scripts/gate.sh` 是完整门禁**；**`scripts/preflight.sh` 是提交前预检**，两者范围不同，不能互相替代。

## 2. 六个治理脚本

| 脚本 | 用途 | 参数 | 退出码 | 何时运行 |
|------|------|------|--------|----------|
| `scripts/env-check.sh` | 检查 `git`、JDK 17+、Android SDK、`gradlew` 是否就绪 | 无 | `0` 就绪 / `1` 缺少前置条件 | 首次上手、换机或构建环境异常时，最先运行 |
| `scripts/install-deps.sh` | 环境检查通过后预热/下载 Gradle 依赖 | `--offline`（仅用本地缓存，不联网） | `0` 成功 / `1` 失败 | `env-check.sh` 通过后；离线开发加 `--offline` |
| `scripts/preflight.sh` | **提交前预检**：拒绝在 `main` 上操作，校验分支/worktree 纪律与敏感暂存文件，运行 `test` | 无 | `0` 通过 / `1` 违反或检查失败 | 每次 `git commit` 前，在独立 worktree 中运行 |
| `scripts/gate.sh` | **完整门禁**：`env-check`、`deps-audit`、`test`、`assembleDebug`；`--release` 额外要求干净工作树与发布前置条件 | `--release`（发布门禁） | `0` 通过 / `1` 失败 | 开 PR 前；发版时用 `./scripts/gate.sh --release` |
| `scripts/deps-audit.sh` | 依赖治理静态检查：版本目录 SSOT、禁动态/`+`/SNAPSHOT 版本、过时/废弃/高危组件提示与豁免台账 | 无 | `0` 通过 / `1` 违规 | 改动依赖时，并由 `gate.sh` 自动调用 |
| `scripts/release-check.sh` | 发版机械判定：SemVer 递增合法性、CHANGELOG、Conventional Commits、门禁状态；**只检查，不自动打 tag**（首个版本的提交审计下界见 [release-policy.md](release-policy.md) 第 2.2 节） | `--skip-gate`（跳过完整门禁，仅机械预检） | `0` 可发版 / `1` 阻断 | 发版流程第一步，见 [cut-a-release.md](../how-to/cut-a-release.md) |

## 3. 其他既有工具脚本

`scripts/build-local.sh` 与 `scripts/build-local.cmd` 负责本地 APK 构建（支持 `-t/--type`、`-a/--abi`、`-s/--skip-signing`、`-c/--clean`），不属于上述 6 个治理契约脚本；**Windows 环境使用 `scripts/build-local.cmd`**。`scripts/branch-protection.sh`（GitHub 分支保护配置）与 `scripts/restore-keystore.sh`（CI 恢复签名密钥）为运维辅助脚本，按需使用。
