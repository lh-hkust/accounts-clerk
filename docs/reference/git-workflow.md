# Hermes - Git 工作流规范

> **Git 流程唯一权威来源（SSOT）**：分支命名、worktree 布局与命名、暂存纪律、提交信息与合并策略。
> 版本判定与 tag 细则见 [release-policy.md](release-policy.md)；完整操作步骤见 [work-with-worktrees.md](../how-to/work-with-worktrees.md) 与 [cut-a-release.md](../how-to/cut-a-release.md)；脚本契约见 [scripts.md](scripts.md)。

## 1. 分支命名与类型

格式固定为 `<type>/<kebab-case>`：全小写、连字符分词，**禁止日期与时间戳**（如 `20261229/`、`feat/login-2026-12-29`）。`<type>` 必须取自 Conventional Commits 1.0.0 类型表：

| type | 用途 | 示例分支 |
|------|------|----------|
| `feat` | 新增面向用户的能力 | `feat/export-password` |
| `fix` | 修复缺陷 | `fix/dek-unlock-retry` |
| `docs` | 仅文档与 CHANGELOG | `docs/governance-specs` |
| `style` | 不影响语义的格式调整 | `style/compose-indent` |
| `refactor` | 重构，不新增能力也不修缺陷 | `refactor/identifier-service` |
| `perf` | 性能优化 | `perf/warning-query` |
| `test` | 新增或修正测试 | `test/binding-invariants` |
| `build` | 构建系统、依赖目录、版本配置 | `build/version-catalog` |
| `ci` | GitHub Actions 与仓库自动化 | `ci/pr-checks` |
| `chore` | 其他维护性改动 | `chore/worktree-cleanup` |
| `revert` | 撤销既有提交 | `revert/legacy-cipher` |

## 2. Worktree 目录、命名与命令

- 所有 worktree 统一放在仓库根下的 `.worktrees/`，不得散落在其他路径。
- 目录名 `<branch-slug>` 由分支名得来：把 `/` 替换为 `-`（与分支类型前缀一起保留，例如 `feat/export-password` → `.worktrees/feat-export-password`）。
- 标准创建与清理命令：

```bash
# 在仓库根目录执行
git worktree add .worktrees/feat-export-password -b feat/export-password
cd .worktrees/feat-export-password

# 合并到 main 之后回到仓库根目录清理
git worktree remove .worktrees/feat-export-password
git worktree prune
git branch -d feat/export-password
```

合并后立即执行上述清理；若远端仍有已合并分支，再删除远端分支。逐步操作见 [work-with-worktrees.md](../how-to/work-with-worktrees.md)。

## 3. 暂存纪律

禁止 `git add .` 与 `git add -A`（会把构建产物、本地密钥或无关改动一并暂存）。逐个暂存具体文件：

```bash
git add hermes-android/data/src/main/java/com/hermes/data/security/KeyManagementServiceImpl.kt
git add docs/reference/logging-spec.md
```

提交前在 worktree 中运行 `scripts/preflight.sh`（用途与退出码见 [scripts.md](scripts.md)）。

## 4. Commit 消息（Conventional Commits 1.0.0）

```text
<type>[optional scope]: <description>

[optional body]

[optional footer(s)]
```

- **语言**：标题与正文一律 **English**，禁止中文；代码标识符、英文技术术语照原样书写。
- **长度**：subject（`type` + `scope` + `: ` + `description` 整行）**≤ 72 字符**，祈使句、首字母小写、句尾不加句号。
- **禁止噪声**：subject 不得包含需求计划编号、任务编号、审查报告问题分级（如 `P0`、`P1`、`#12`、`001-MVP`、`phase-2`）。追溯信息放在 PR 描述，不放进标题。
- **正文与脚注**：可选且简洁；破坏性变更在脚注写 `BREAKING CHANGE: <English description>`。

正面示例：

```text
feat(export): require password confirmation before exporting
fix(keystore): retry dek unwrap after lockscreen unlock
docs(reference): add logging redaction contract
refactor(domain): split identifier validation from service
ci(workflows): pin action versions by commit sha
```

反面示例与原因：

| 反面示例 | 违规点 |
|----------|--------|
| `feat(导出): 支持密码保护导出` | 含中文 |
| `feat(export): implement P0/P1 export protection` | 标题含审查报告问题分级 |
| `feat: 001-MVP 用户旅程第2阶段` | 含中文与需求计划编号 |
| `fix: resolve #12 keystore crash` | 标题含问题编号 |
| `feat(export): add password-protected export with recovery questions and backup code support` | subject 超过 72 字符 |
| `Merge branch 'main' into mvp` | 非 Conventional Commits（应使用 Squash Merge） |

## 5. Squash Merge 与 PR 标题

- 合并到 `main` **只允许 Squash Merge**，保持 `main` 线性历史，每个合入条目是一次原子变更。
- PR 标题即 Squash Merge 后的最终 commit message，因此必须完全满足第 4 节规则；分支上的多个中间提交不直接出现在 `main`。
- PR 描述承载中文说明与追溯信息（需求、审查记录等），不污染提交标题。

## 6. Tag 规则摘要

只允许在 `main` 的发布提交上打 `vX.Y.Z` annotated tag 并附发布说明；禁止过程标签（如 `merged/`、`phase/`、`review/`），禁止改写或强推已发布 tag，非发布版本不打 tag。判定条件、版本递增规则与推送要求见 [release-policy.md](release-policy.md)，执行步骤见 [cut-a-release.md](../how-to/cut-a-release.md)。
