# Hermes - 版本与发版判定规范

> **版本与发版判定唯一权威来源（SSOT）**：SemVer 递增、Coding Agent 自主发版的机械判定、CHANGELOG 规则与 tag 规则。
> 分支、提交与合并规则见 [git-workflow.md](git-workflow.md)；发版执行步骤只写在 [cut-a-release.md](../how-to/cut-a-release.md)；门禁脚本契约见 [scripts.md](scripts.md)。

## 1. 版本号与递增规则

遵循 [SemVer 2.0.0](https://semver.org/lang/zh-CN/)：`MAJOR.MINOR.PATCH`，先行版本号与构建元数据不用于发布 tag。

- **1.0 之前**使用 `0.MINOR.PATCH`，此阶段 `MINOR` 可包含破坏性变更，用户不得假定 `0.x` 之间兼容。
- 首个发布版本为 `0.1.0`（tag `v0.1.0`）；后续按本节规则递增。
- `versionName` 与 tag 去掉 `v` 前缀后一致，发布时由 tag 注入；`versionCode` 为单调递增整数（每次发布必须严格大于上一次，不可复用或回退）。

按 `main` 自上一个发布提交以来的 Conventional Commits 判定 bump：

| 提交类型 | `0.x` 阶段 bump | `>= 1.0` 阶段 bump |
|----------|----------------|--------------------|
| 含 `BREAKING CHANGE:` 脚注或 `!` 标记 | `MINOR` | `MAJOR` |
| `feat` | `MINOR` | `MINOR` |
| `fix`（含安全修复） | `PATCH` | `PATCH` |
| 仅 `docs` / `style` / `chore` / `ci` / `test` / `build`（无用户可见行为变化） | 不发版 | 不发版 |
| `perf` / `refactor` 且无行为变化 | 不发版 | 不发版 |
| 同时存在多种类型 | 取最高档，只发一个版本 | 同左 |

纯文档、格式化、CI 维护或依赖锁文件调整不单独触发发版；若与功能同批合并，则随该功能版本一起发布。

## 2. Coding Agent 自主发版判定（机械条件）

### 2.1 触发条件（须同时满足）

- T1：目标为 `main` 上的发布提交，且自上一个 `vX.Y.Z` tag 以来存在至少一条 `feat`、`fix` 或破坏性变更提交。
- T2：已按第 1 节确定唯一目标版本 `X.Y.Z`，且该版本严格大于现有最大 tag（`0.1.0` 为首个候选）。
- T3：CHANGELOG 中 `## [Unreleased]` 已归档为 `## [X.Y.Z] - YYYY-MM-DD`，并重新建立空的 `## [Unreleased]`。

### 2.2 阻断条件（任一命中即停止，不得发版）

- B1：工作树不干净，或当前不在 `main` 的发布提交上。
- B2：存在未通过检查的提交，或自上一个发布以来有非 Conventional Commits 标题。
- B3：`versionCode` 未单调递增，或 `versionName` 与拟打 tag 不一致。
- B4：`scripts/release-check.sh` 返回非零。
- B5：CHANGELOG 缺失、版本小节缺失，或与本次提交清单不一致。
- B6：命中第 2.4 节任一需人类拍板的情形。

**首个版本的审计起点**：在尚无 `vX.Y.Z` tag 时，B2 的提交标题审计以仓库根 `.release-baseline` 记录的治理前最后一个上游提交为下界，仅审计其后的提交；该提交及之前的上游历史属不可变、治理前历史，仅为首个 `0.1.0` 豁免，不得据此放宽后续版本的提交规范。一旦存在任何 `vX.Y.Z` tag，审计下界一律改为最新 tag，`.release-baseline` 自动失效。

### 2.3 质量门禁

- 必须运行完整门禁 `scripts/gate.sh --release` 且返回 `0`（含干净工作树与发布前置条件）；门禁状态由 `scripts/release-check.sh` 做机械复核。
- 门禁红 = 不发版；不得以「稍后补跑」或本地跳过参数绕过。

### 2.4 需人类明确拍板的情形（Coding Agent 不得自主发版）

- MAJOR 变更，或 `0.x → 1.0.0` 的里程碑发布。
- 签名配置、Keystore、KEK/DEK 信封加密或密码派生参数变更（涉及用户能否解锁历史数据）。
- 数据库 schema 迁移或导出文件格式破坏性变更（可能导致已有数据不可读）。
- 任何安全漏洞披露、密钥轮换或需要同步公告的发布。

此类情形由人类决定版本与发布时机，并确认迁移/兼容说明后再执行 [cut-a-release.md](../how-to/cut-a-release.md)。

## 3. CHANGELOG 规则

- 仓库根 `CHANGELOG.md` 遵循 [Keep a Changelog 1.1.0](https://keepachangelog.com/zh-CN/1.1.0/) 与 SemVer；用中文描述变更，标识符与版本号保留英文原样。
- 顶部始终保留 `## [Unreleased]`，下设 `Added` / `Changed` / `Fixed` / `Security` / `Deprecated` / `Removed` 六个小节；首个版本 `0.1.0` 已归档，此后每次发布归档对应版本小节。
- 每个发布版本小节标题为 `## [X.Y.Z] - YYYY-MM-DD`，只列用户可感知变更，按上列小节归类；条目用 English Conventional Commits 无法表达的业务语义以中文一句话说明，不粘贴原始 commit 列表。
- 每次改变可观察行为的变更应在 `## [Unreleased]` 对应小节留一条记录；纯文档与内部 chore 可不写入。

## 4. Tag 命名与推送

- 命名：仅 `vX.Y.Z`（annotated tag），必须打在 `main` 的发布提交上，tag 消息须附发布说明（至少包含版本号与本次 CHANGELOG 摘要）。
- 禁止过程标签（如 `merged/`、`phase/`、`review/`）；非发布版本不打 tag。
- tag 一旦推送即为不可变历史：禁止改写、删除或强推已发布 tag；发布后发现缺陷必须发新的 PATCH 版本。
- 仅当第 2 节全部条件满足后推送该 tag；推送与 CI 构建的准确命令见 [cut-a-release.md](../how-to/cut-a-release.md)。

## 5. 版本注入与工具链现状

- `.github/workflows/release.yml` 只在推送 `vX.Y.Z` tag 时触发，不自动打 tag；由 tag 解析 `VERSION_NAME`，并由 `git rev-list --count HEAD` 生成单调递增的 `VERSION_CODE` 注入 Gradle，使产物版本与本规范一致。
- `hermes-android/app/build.gradle.kts` 中 `versionName` 默认回退为 `0.0.0-dev`（非发布占位），发布时必须由 tag 注入，不得直接发布默认版本号。
- 工具链已收敛为 AGP 8.9.1 + Gradle 8.11.1 + CI JDK 17；本机 JDK 25 与 Gradle 8.11.1 / Kotlin 2.1.0 不兼容，本地构建需 JDK 21（见 [dependency-governance.md](dependency-governance.md) 与 [getting-started.md](../tutorials/getting-started.md)）。
