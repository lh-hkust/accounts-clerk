# AGENTS.md — Hermes Coding Agent 入口

> 本页是**路由与最少量事实**，不复制规范正文：具体规则一律一行链接指向 `docs/reference/*` 或 `docs/how-to/*` 的唯一权威来源（SSOT）。全量文档索引见 [docs/README.md](docs/README.md)。

## 1. 一句话初心与核心事实

Hermes（旧名 accounts-clerk）是本地优先的 Android 账号与多因子认证组件管理工具：在邮箱、手机号（及规划中的设备绑定认证器、密码）停用前，让用户掌握所有关联账号并提前预警，避免账号无法登录、难以找回。

影响编辑方式的事实：

- **本地加密、数据不出设备**：SQLCipher + Android Keystore（DEK+KEK 信封加密），无云端同步；安全边界见 [data-security.md](docs/explanation/data-security.md)。
- **技术栈与分层**：Kotlin + Compose + Hilt + Room，DDD 分层 `app / presentation / domain / data`；见 [architecture.md](docs/explanation/architecture.md)。
- **聚合不变量与 Repository 访问**：核心聚合根 `ApplicationAccount` 的不变量（同一应用内账户标识唯一、同一账户同一身份标识不可重复绑定）；聚合根操作必须经 Repository，禁止直接操作数据库；见 [architecture.md](docs/explanation/architecture.md)。
- **OpenSpec 驱动**：需求变更先更新 `openspec/changes/*/specs/*/spec.md`，禁止未更新规格直接改代码；见 [architecture.md](docs/explanation/architecture.md)。
- **TDD 先测试**：输出实现代码前先输出测试用例，遵循红-绿-重构；见 [tdd-workflow.md](docs/how-to/tdd-workflow.md)。
- **显示与日志分离**：UI 默认全文显示身份标识值（[domain-terms.md](docs/reference/domain-terms.md)），但日志任何级别都必须脱敏（[logging-spec.md](docs/reference/logging-spec.md)）。
- **版本范围**：V1 为身份标识、应用账户、标识绑定与停用预警；V2 规划设备绑定认证因子（如 Microsoft Authenticator）与密码纳管；见 [domain-terms.md](docs/reference/domain-terms.md)、[roadmap.md](docs/explanation/roadmap.md)。
- **语言约定**：文档以中文为主；代码标识符、日志与 commit message 用英文；见 [git-workflow.md](docs/reference/git-workflow.md)、[logging-spec.md](docs/reference/logging-spec.md)。
- **发行与 CI 事实**：首个发布 tag 为 `v0.1.0`，后续版本判定见 [release-policy.md](docs/reference/release-policy.md)；面向 `main` 的 PR 触发 [pr-checks.yml](.github/workflows/pr-checks.yml)，发布构建由 `vX.Y.Z` tag 推送触发 [release.yml](.github/workflows/release.yml)，非 `main` 推送触发。

## 2. 最短命令表

从仓库根目录运行（Windows 本地构建用 `scripts/build-local.cmd`）；全部 6 个治理脚本的参数、退出码与运行时机见 [scripts.md](docs/reference/scripts.md)。

| 命令 | 用途 |
|------|------|
| `./scripts/env-check.sh` | 前置环境检查 |
| `./scripts/install-deps.sh` | Gradle 依赖预热 |
| `./scripts/preflight.sh` | 提交前预检 |
| `./scripts/gate.sh`（发版加 `--release`） | 完整门禁 |
| `./scripts/deps-audit.sh` | 依赖治理检查 |
| `./scripts/build-local.sh -t debug -a arm64` | 本地 debug APK 构建 |

## 3. 验证证据红线

- 任何「已修复 / 已验证 / 已通过」声明必须绑定可复现证据（命令及输出、测试名、产物路径）；**无证据 = 未完成**。
- 门禁红不交付、不发版；不允许跳过门禁或用本地参数绕过。
- 功能必须真正接线；只在文档、规格或报告中宣称实现（纸面交付）视为缺陷。
- 严禁谎报通过或把未运行的检查写成已通过；未验证的步骤如实标注。

## 4. 禁止事项（细则见链接，不在此展开）

| 禁止 | 唯一权威来源 |
|------|--------------|
| 中文 commit message 或 PR 标题 | [git-workflow.md](docs/reference/git-workflow.md) |
| 冗长标题（含需求编号、任务号或审查问题分级） | [git-workflow.md](docs/reference/git-workflow.md) |
| 非发布版本打 tag、过程标签或改写已发布 tag | [release-policy.md](docs/reference/release-policy.md) |
| 在 `main` 上开发或提交 | [git-workflow.md](docs/reference/git-workflow.md) · [scripts.md](docs/reference/scripts.md) |
| `git add .` / `git add -A` | [git-workflow.md](docs/reference/git-workflow.md) |
| 日志泄露身份标识值、密码、密钥或导出明文 | [logging-spec.md](docs/reference/logging-spec.md) |
| 在 `build.gradle.kts` 硬编码第三方库版本 | [dependency-governance.md](docs/reference/dependency-governance.md) |
| 吞异常、向 UI 暴露原始异常信息 | [exception-handling.md](docs/reference/exception-handling.md) |

## 5. 交付前最小闭环

按顺序只加载所需文档，不在开工时通读全部规范：

1. 确认规格覆盖 → `openspec/changes/*/specs/*/spec.md`（[tdd-workflow.md](docs/how-to/tdd-workflow.md)）。
2. 先测试后实现并跑通相关检查 → [tdd-workflow.md](docs/how-to/tdd-workflow.md)、[scripts.md](docs/reference/scripts.md)。
3. 在独立 worktree 中按规范暂存与提交 → [work-with-worktrees.md](docs/how-to/work-with-worktrees.md)、[git-workflow.md](docs/reference/git-workflow.md)。
4. 开 PR 前跑完整门禁并留存证据 → [scripts.md](docs/reference/scripts.md)。

## 6. 按需深入路由（一个需求只加载对应文档）

| 需求 | 起点文档 |
|------|----------|
| 改代码：Kotlin 命名与风格 | [coding-conventions.md](docs/reference/coding-conventions.md) |
| 改代码：TDD 输出顺序与测试组织 | [tdd-workflow.md](docs/how-to/tdd-workflow.md) |
| 发版：SemVer bump、自主发版判定、人类拍板 | [release-policy.md](docs/reference/release-policy.md) |
| 发版：执行步骤 | [cut-a-release.md](docs/how-to/cut-a-release.md) |
| 日志：级别、字段与脱敏 | [logging-spec.md](docs/reference/logging-spec.md) |
| 异常：分层、映射与用户提示 | [exception-handling.md](docs/reference/exception-handling.md) |
| 依赖：版本目录、升级分层、豁免台账 | [dependency-governance.md](docs/reference/dependency-governance.md) |
| 分支命名、暂存与提交 | [git-workflow.md](docs/reference/git-workflow.md) |
| worktree 创建与清理 | [work-with-worktrees.md](docs/how-to/work-with-worktrees.md) |
| 领域术语、状态枚举与显示策略 | [domain-terms.md](docs/reference/domain-terms.md) |
| UI 用语映射与禁用语 | [ui-glossary.md](docs/reference/ui-glossary.md) · [ui-terminology-guide.md](docs/explanation/ui-terminology-guide.md) |
| 架构与 DDD 分层 | [architecture.md](docs/explanation/architecture.md) |
| 数据模型与表结构 | [data-model.md](docs/reference/data-model.md) |
| 导出文件格式 | [export-file-format.md](docs/reference/export-file-format.md) |
| 安全与加密设计 | [data-security.md](docs/explanation/data-security.md) |
| UI 规范与交互流程 | [ui-design.md](docs/explanation/ui-design.md) |
| 排障：环境、构建与常见失败 | [getting-started.md](docs/tutorials/getting-started.md) |
| 排障：典型问题与审视清单 | [common-pitfalls.md](docs/explanation/common-pitfalls.md) |
| 产品初心与核心价值 | [vision.md](docs/explanation/vision.md) |
| 路线图与版本范围 | [roadmap.md](docs/explanation/roadmap.md) |
| 卡片手势与视觉反馈 | [card-gesture-design.md](docs/explanation/card-gesture-design.md) |
| PR 与贡献流程索引 | [CONTRIBUTING.md](CONTRIBUTING.md) |
| 全量文档索引 | [docs/README.md](docs/README.md) |

## 7. 本页不维护的内容

提交格式、分支命名、worktree 清理、SemVer bump 判定、日志字段、异常映射、依赖升级流程与脚本参数均不在此展开，按第 6 节路由到对应 SSOT；若发现本页与 SSOT 冲突，以 SSOT 为准并回报维护者。
