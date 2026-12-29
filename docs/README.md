# Hermes 文档中心

> 按 [Diátaxis](https://diataxis.fr/) 四象限组织：本页只做 quadrant 说明、全量索引与受众路由，不复制各规范文件的具体内容（单源真理）。

## Diátaxis 四象限

| 象限 | 定位 | 回答的问题 | 典型内容 |
|------|------|------------|----------|
| **Tutorials（学）** | 以学习为导向，带读者完成第一个完整流程 | 「怎么入门？」 | 快速上手教程 |
| **How-to（做）** | 以任务为导向，给出达成具体目标的操作步骤 | 「怎么完成某件事？」 | 工作流、TDD、发布操作 |
| **Reference（查）** | 以信息为导向，提供权威、无歧义的规格与字段说明 | 「具体规定是什么？」 | 术语、规范、数据模型、文件格式 |
| **Explanation（懂）** | 以理解为导向，解释背景、权衡与设计决策 | 「为什么这样设计？」 | 愿景、路线图、架构、领域模型、常见陷阱 |

**权威来源**：
- 统一术语、状态枚举与显示策略以 [`docs/reference/domain-terms.md`](reference/domain-terms.md) 为唯一权威来源。
- 需求规格以 `openspec/changes/*/specs/*/spec.md` 为唯一权威来源；代码变更须先更新规格。
- 编码、日志、异常、依赖、Git 与发布规范以 Reference 象限各规范文件为唯一权威来源。

---

## 全量文档索引

### Tutorials（学）

| 文档 | 说明 |
|------|------|
| [getting-started.md](tutorials/getting-started.md) | 本地构建与首次运行入门 |

### How-to（做）

| 文档 | 说明 |
|------|------|
| [work-with-worktrees.md](how-to/work-with-worktrees.md) | 用 worktree 并行开展多个任务 |
| [tdd-workflow.md](how-to/tdd-workflow.md) | 红-绿-重构 TDD 流程与 AI 输出顺序约束 |
| [cut-a-release.md](how-to/cut-a-release.md) | 发布操作步骤 |

### Reference（查）

| 文档 | 说明 |
|------|------|
| [git-workflow.md](reference/git-workflow.md) | 分支命名、提交与协作规范 |
| [release-policy.md](reference/release-policy.md) | SemVer 版本与标签策略 |
| [logging-spec.md](reference/logging-spec.md) | 日志级别与敏感信息约束 |
| [exception-handling.md](reference/exception-handling.md) | 异常分层与跨层映射规范 |
| [dependency-governance.md](reference/dependency-governance.md) | 依赖引入与治理规范 |
| [scripts.md](reference/scripts.md) | 仓库脚本清单与用法 |
| [domain-terms.md](reference/domain-terms.md) | **统一术语权威来源**（NIST 术语、显示策略、状态枚举） |
| [data-model.md](reference/data-model.md) | 数据库表结构、约束与索引 |
| [export-file-format.md](reference/export-file-format.md) | `.hexport` 加密容器与明文 JSON 格式 |
| [coding-conventions.md](reference/coding-conventions.md) | Kotlin 编码规约 |
| [ui-glossary.md](reference/ui-glossary.md) | 领域术语到 UI 用语的映射表 |

### Explanation（懂）

| 文档 | 说明 |
|------|------|
| [vision.md](explanation/vision.md) | 项目愿景与核心价值 |
| [roadmap.md](explanation/roadmap.md) | 阶段规划与后续方向（含预置应用清单） |
| [architecture.md](explanation/architecture.md) | 六边形架构、DDD 分层与方法论约束 |
| [domain-model.md](explanation/domain/domain-model.md) | 聚合根、实体、值对象与领域服务 |
| [aggregates.md](explanation/domain/aggregates.md) | 聚合边界与属性详情 |
| [event-storming.md](explanation/domain/event-storming.md) | 领域事件与命令清单 |
| [data-security.md](explanation/data-security.md) | 数据库加密、导出加密、密钥管理与风险说明 |
| [ui-design.md](explanation/ui-design.md) | 界面规范与已定稿交互流程 |
| [card-gesture-design.md](explanation/card-gesture-design.md) | 卡片手势与视觉反馈 |
| [common-pitfalls.md](explanation/common-pitfalls.md) | 典型问题与审视 Checklist |
| [ui-terminology-guide.md](explanation/ui-terminology-guide.md) | UI 用语设计原则与禁用语 |

---

## 受众路由

| 受众 | 入口 | 推荐阅读路径 |
|------|------|--------------|
| **Coding Agent** | 根 [`AGENTS.md`](../AGENTS.md) | 先读 [`AGENTS.md`](../AGENTS.md) 与 `openspec/changes/*/specs/*/spec.md`；按任务查 [Reference](reference/domain-terms.md)（术语/编码/日志/异常/依赖/Git/发布规范）、[How-to](how-to/tdd-workflow.md)、[Architecture](explanation/architecture.md)；实现前对照 [common-pitfalls.md](explanation/common-pitfalls.md) |
| **社区开发者** | 根 [`README.md`](../README.md) → [`CONTRIBUTING.md`](../CONTRIBUTING.md) | [getting-started.md](tutorials/getting-started.md) → [work-with-worktrees.md](how-to/work-with-worktrees.md) / [tdd-workflow.md](how-to/tdd-workflow.md) → 相关 [Reference](reference/git-workflow.md) 与 [release-policy.md](reference/release-policy.md) |
| **用户** | 根 [`README.md`](../README.md) | [vision.md](explanation/vision.md) 了解价值 → [roadmap.md](explanation/roadmap.md) 查看规划 → [ui-design.md](explanation/ui-design.md) 了解界面；功能使用说明以应用内引导为准 |
