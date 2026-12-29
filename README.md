# Hermes

Hermes（旧名 accounts-clerk）是一款**本地优先、数据不出设备**的 Android 账号与多因子认证组件管理工具：帮你管理各账号关联的邮箱、手机号等验证渠道，在它们停用前提前预警受影响账号，避免账号无法登录、难以找回。数据经 SQLCipher + Android Keystore 加密，仅保存在本机。

> **发行状态**：已发布 `v0.1.0`（变更记录见 [CHANGELOG.md](CHANGELOG.md)），也可从源码构建（见下方「用户」入口）。

**按身份分流**

| 你是 | 直接前往 |
|------|----------|
| 用户 | [用户](#用户)：功能现状、构建安装、隐私与路线图 |
| 社区开发者 | [社区开发者](#社区开发者)：架构、编码与贡献流程 |
| Coding Agent | [Coding Agent](#coding-agent)：[AGENTS.md](AGENTS.md) 与按需深入路由 |

---

## 用户

如果你想了解 Hermes 能做什么、如何构建安装，以及数据如何被保护，从这里开始。

**功能现状**

| 能力 | 说明 |
|------|------|
| 身份标识 | 管理手机号、邮箱及其停用计划 |
| 应用账户 | 管理各应用账号、状态与扩展信息 |
| 标识绑定 | 维护标识与账户的关联及用途（登录、验证、找回等） |
| 停用预警 | 提前预警并展示受影响账号范围 |
| 首页概览 | 预警概览与快捷入口 |
| 本地加密 | SQLCipher 数据库加密与访问密码解锁，数据不出设备 |

统一术语、状态枚举与显示策略见 [domain-terms.md](docs/reference/domain-terms.md)；产品价值与设计原则见 [vision.md](docs/explanation/vision.md)。

**入口**

- **安装 / 构建**：从零构建 debug APK、环境检查与常见失败排查见 [getting-started.md](docs/tutorials/getting-started.md)。
- **隐私与数据**：数据库加密、导出加密、密钥管理与风险说明见 [data-security.md](docs/explanation/data-security.md)。
- **路线图**：已支持能力与后续方向（设备绑定认证因子如 Microsoft Authenticator、密码纳管等）见 [roadmap.md](docs/explanation/roadmap.md)。

---

## 社区开发者

如果你想阅读代码、提 issue 或提交 PR，从这里开始。

- **架构与术语**：六边形架构与 DDD 分层见 [architecture.md](docs/explanation/architecture.md)；数据模型与表结构见 [data-model.md](docs/reference/data-model.md)；统一语言以 [domain-terms.md](docs/reference/domain-terms.md) 为准。
- **编码与 TDD**：[coding-conventions.md](docs/reference/coding-conventions.md) 与 [tdd-workflow.md](docs/how-to/tdd-workflow.md)；日志与异常约束见 [logging-spec.md](docs/reference/logging-spec.md)、[exception-handling.md](docs/reference/exception-handling.md)。
- **贡献流程**：环境、分支、提交、门禁与 PR 检查清单见 [CONTRIBUTING.md](CONTRIBUTING.md)；用户可感知变更记录见 [CHANGELOG.md](CHANGELOG.md)。
- **工程入口**：主工程位于 `hermes-android/`（Kotlin + Compose + Hilt + Room），治理脚本位于 `scripts/`，需求规格位于 `openspec/changes/`。

---

## Coding Agent

如果你是自动化编码 Agent，先读入口约束再按需加载规范：

- **[AGENTS.md](AGENTS.md)**：产品初心、影响编辑方式的核心事实、最短命令表、验证证据红线、禁止事项与**按需深入路由表**（按任务只加载对应文档）。
- **[docs/README.md](docs/README.md)**：全量文档索引与受众路由；需求规格以 `openspec/changes/*/specs/*/spec.md` 为权威来源。
- 具体规则不在此页或规范入口中重复：按 [AGENTS.md](AGENTS.md) 的路由表只加载当前任务所需的权威文档。

---

## 文档地图

全部文档按 Diátaxis 四象限组织，象限说明、全量索引与路由统一见 [docs/README.md](docs/README.md)：

- [docs/tutorials/](docs/tutorials/)
- [docs/how-to/](docs/how-to/)
- [docs/reference/](docs/reference/)
- [docs/explanation/](docs/explanation/)
