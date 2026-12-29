# 参与 Hermes 贡献

欢迎**人类社区开发者**与 **AI Coding Agent** 共同参与 Hermes。

- 若你是 AI Agent，请先读 [AGENTS.md](AGENTS.md)：那份文件给出身份事实、验证证据红线、禁止事项与按需深入路由。
- 本页只做贡献流程的快速索引，**不复制规范正文**；所有具体规则由下方链接的唯一权威来源（SSOT）维护。

> Hermes 是本地优先的 Android 账号与多因子认证组件管理工具，帮助用户在邮箱、手机号等认证因子停用前掌握受影响账号。产品初心见 [vision.md](docs/explanation/vision.md)，统一术语以 [domain-terms.md](docs/reference/domain-terms.md) 为准。

## 1. 两类贡献者的起点

| 贡献者 | 起点 |
|--------|------|
| 人类社区开发者 | 本地构建 [getting-started.md](docs/tutorials/getting-started.md) → 本页 Quick Reference → 目标规范 |
| AI Coding Agent | [AGENTS.md](AGENTS.md) → 按任务查第 6 节按需深入路由，不一次性通读全库 |

## 2. Quick Reference

每行只给一个环节与对应 SSOT：

| 环节 | 一行入口（唯一权威来源） |
|------|--------------------------|
| 环境入口 | [getting-started.md](docs/tutorials/getting-started.md) |
| 脚本参数与退出码 | [scripts.md](docs/reference/scripts.md) |
| 分支命名与暂存 | [git-workflow.md](docs/reference/git-workflow.md) |
| worktree 创建与清理 | [work-with-worktrees.md](docs/how-to/work-with-worktrees.md) |
| Commit 与 PR 标题 | [git-workflow.md](docs/reference/git-workflow.md) |
| 门禁与预检 | [scripts.md](docs/reference/scripts.md) |
| PR 检查 | [pr-checks.yml](.github/workflows/pr-checks.yml)（规范见 [git-workflow.md](docs/reference/git-workflow.md)） |
| 合并与发版 | [git-workflow.md](docs/reference/git-workflow.md) · [release-policy.md](docs/reference/release-policy.md) · [cut-a-release.md](docs/how-to/cut-a-release.md) |
| 文档同步 | [docs/README.md](docs/README.md) · [CHANGELOG.md](CHANGELOG.md) |

## 3. 语言约定（按载体查规范）

| 载体 | 权威来源 |
|------|----------|
| 文档 | [docs/README.md](docs/README.md) · [domain-terms.md](docs/reference/domain-terms.md) |
| 代码标识符与编码风格 | [coding-conventions.md](docs/reference/coding-conventions.md) |
| 日志与异常消息 | [logging-spec.md](docs/reference/logging-spec.md) · [exception-handling.md](docs/reference/exception-handling.md) |
| Commit message 与 PR 标题 | [git-workflow.md](docs/reference/git-workflow.md) |

## 4. 文档更新要求

- 任何改变可观察行为的变更，须在同一次贡献中同步相应文档，并在 [CHANGELOG.md](CHANGELOG.md) 的 `## [Unreleased]` 留一条记录；条目归类与归档规则见 [release-policy.md](docs/reference/release-policy.md) 第 3 节。
- 需求或规格变更须先更新 `openspec/changes/*/specs/*/spec.md`，再修改代码；见 [architecture.md](docs/explanation/architecture.md)、[tdd-workflow.md](docs/how-to/tdd-workflow.md)。
- 不确定该更新哪篇文档时，从 [docs/README.md](docs/README.md) 的受众路由与全量索引定位，勿另建重复规范。

## 5. PR 检查清单

详细条目与判定条件见所链规范，此处只列核对项：

- [ ] 分支命名与暂存符合 [git-workflow.md](docs/reference/git-workflow.md)。
- [ ] worktree 位置与合并后清理符合 [work-with-worktrees.md](docs/how-to/work-with-worktrees.md)。
- [ ] 提交前预检与完整门禁均返回 `0`；见 [scripts.md](docs/reference/scripts.md)。
- [ ] 验证声明附可复现证据，见 [AGENTS.md](AGENTS.md)。
- [ ] PR 标题符合 [git-workflow.md](docs/reference/git-workflow.md)，追溯信息写在 PR 描述而非标题。
- [ ] 先有测试再有实现，业务逻辑与规格一致；见 [tdd-workflow.md](docs/how-to/tdd-workflow.md)、[common-pitfalls.md](docs/explanation/common-pitfalls.md)。
- [ ] 日志脱敏符合 [logging-spec.md](docs/reference/logging-spec.md)。
- [ ] 异常映射符合 [exception-handling.md](docs/reference/exception-handling.md)。
- [ ] 依赖变更符合 [dependency-governance.md](docs/reference/dependency-governance.md)。
- [ ] 相关文档与 `CHANGELOG.md` 的 `## [Unreleased]` 已同步（[release-policy.md](docs/reference/release-policy.md)）。

## 6. 安全报告与行为准则

仓库目前没有独立的 `SECURITY.md` 或 `CODE_OF_CONDUCT.md`：发现安全漏洞请通过私有渠道联系维护者、勿公开披露细节；参与讨论请对事不对人、保持友善。

## 7. 单源真理声明

**本页不复制规范正文**：所有格式、参数、退出码与判定条件只在上表链接的 SSOT 中维护；若出现冲突，以链接指向的 SSOT 为准。

## 8. 相关入口

- [AGENTS.md](AGENTS.md) — AI Agent 的约束总览与按需深入路由表。
- [docs/README.md](docs/README.md) — Diátaxis 四象限全量文档索引与受众路由。
- [vision.md](docs/explanation/vision.md) — 产品初心与核心价值。
