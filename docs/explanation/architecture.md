# Hermes - 架构设计文档

> 术语与显示策略以 [统一语言术语表](../reference/domain-terms.md) 为权威来源；本文部分早期示例中的 `Account`/`Contact`/`Credential` 类名按该术语表对应为 `ApplicationAccount`/`IdentifierBinding`/`IdentityIdentifier`。

---

## 〇、方法论约束（长期有效）

| 方法论 | 约束 |
|--------|------|
| **DDD** | 围绕领域模型设计代码；核心聚合根是 `ApplicationAccount`，不变量：**同一应用内账户标识必须唯一**、**同一账户同一身份标识不能重复绑定**。聚合根操作必须通过 Repository，禁止直接操作数据库。 |
| **TDD** | 所有业务逻辑必须有对应的单元测试；输出实现代码前先输出测试用例，遵循红-绿-重构循环。详见 [TDD 工作流程](../how-to/tdd-workflow.md)。 |
| **OpenSpec** | 所有需求变更必须通过 `openspec/changes/*/specs/*/spec.md` 规格文件驱动，禁止未更新规格直接修改代码。 |

补充约束：不要生成敏捷相关文档；审视实现必须对照需求规格、原型与领域术语表验证一致性。

---

## 一、架构概述

### 1.1 架构风格

采用 **六边形架构（Hexagonal Architecture / Ports & Adapters）** 结合 **DDD 分层**，核心思想是：

| 原则 | 说明 |
|------|------|
| **核心独立** | 领域层不依赖外部技术，所有外部依赖通过接口（端口）接入 |
| **依赖倒置** | 高层模块不依赖低层模块，都依赖抽象 |
| **端口与适配器** | 通过端口定义交互契约，适配器实现具体技术 |

### 1.2 DDD 分层结构

| 层级 | 职责 | 依赖方向 |
|------|------|----------|
| **接口层** | 用户界面展示、API 接口 | 依赖应用层 |
| **应用层** | 用例编排、业务流程协调 | 依赖领域层 |
| **领域层** | 核心业务逻辑、领域模型 | 无外部依赖 |
| **基础设施层** | 数据持久化、外部服务集成 | 实现领域层定义的端口，依赖领域层（依赖倒置） |

---

## 二、六边形架构图

```mermaid
flowchart TD
    subgraph 外部世界 [外部世界]
        UI[UI界面]
        DB[(SQLCipher数据库)]
        Keystore[(Android Keystore)]
        Export[导出文件]
    end
    
    subgraph 六边形架构 [六边形架构]
        subgraph 端口 [Ports]
            UI_PORT[UI输入端口]
            REPO_PORT[仓储输出端口]
            SEC_PORT[安全服务端口]
        end
        
        subgraph 领域层 [Domain Layer - 核心]
            AGG[聚合根/实体]
            VO[值对象]
            SRV[领域服务]
            EVT[领域事件]
        end
        
        subgraph 应用层 [Application Layer]
            UC[Use Cases]
        end
        
        subgraph 适配器 [Adapters]
            VM[ViewModel适配器]
            REPO_IMPL[Repository实现]
            SEC_IMPL[安全服务实现]
            EXP_IMPL[导出适配器]
        end
    end
    
    UI -->|调用| UI_PORT
    UI_PORT -->|触发| UC
    UC -->|操作| AGG
    UC -->|查询| REPO_PORT
    REPO_PORT <-->|实现| REPO_IMPL
    REPO_IMPL -->|读写| DB
    
    AGG -->|需要| SEC_PORT
    SEC_PORT <-->|实现| SEC_IMPL
    SEC_IMPL -->|存储| Keystore
    
    UC -->|执行| EXP_IMPL
    EXP_IMPL -->|生成| Export
    
    style 领域层 fill:#e8f5e9,stroke:#4caf50,stroke-width:2px
```

---

## 三、模块结构

```
hermes-android/                     # Gradle 多模块工程，依赖方向单向向内
├── app/                            # 应用壳：MainActivity、HermesApplication、DI 装配
├── presentation/                   # 接口层 + 应用层（UI、ViewModel、UseCase、WorkManager）
│   ├── ui/                         # Compose 组件、页面、导航、主题
│   ├── viewmodel/                  # UI 状态与用户操作收敛
│   ├── usecase/                    # 用例编排（按 account/binding/identifier/export/... 分包）
│   └── workmanager/                # 定时任务（停用检查等）
├── domain/                         # 领域层（核心，无 Android/持久化框架依赖）
│   ├── model/                      # 聚合根与实体：ApplicationAccount、IdentityIdentifier、WarningRecord...
│   ├── valueobject/                # 值对象：IdentifierType、AccountStatus、BindingPurpose...
│   ├── repository/                 # 仓储端口（接口）
│   └── service/                    # 领域服务：ImpactAnalysisService、CryptoExportService...
└── data/                           # 基础设施层
    ├── dao/ + entity/ + db/        # Room DAO、实体、SQLCipher 数据库与迁移
    ├── repository/                 # 仓储端口实现
    ├── security/                   # 密钥管理与加密服务实现
    ├── preferences/                # DataStore 偏好设置
    └── preset/                     # 预置应用清单
```

依赖方向：`app → presentation → domain ← data`（`domain` 不依赖 `presentation` 或 `data`；`data` 通过实现 `domain` 的仓储/服务端口接入）。

---

## 四、各层职责与组件

### 4.1 接口层（Interface Layer）

| 组件 | 职责 | 说明 |
|------|------|------|
| **UI组件** | 用户界面展示 | Compose组件、Activity |
| **ViewModel** | UI状态管理 | 作为适配器，调用Use Cases |
| **Navigation** | 页面路由管理 | Jetpack Navigation |

### 4.2 应用层（Application Layer）

| 组件 | 职责 | 说明 |
|------|------|------|
| **Use Cases** | 业务流程编排 | 协调领域对象和仓储操作 |

**核心 Use Cases**（以代码为准，位于 `presentation/src/main/java/com/hermes/presentation/usecase/`）：
- `AddAccountUseCase` / `UpdateAccountUseCase` / `DeleteAccountUseCase` - 账户增删改
- `BindIdentifierUseCase` / `SwitchBindingIdentifierUseCase` - 标识绑定与批量更换
- `ScheduleDeactivationUseCase` / `CancelDeactivationUseCase` - 停用计划
- `GetWarningListUseCase` / `HandleWarningUseCase` - 预警查询与处理

### 4.3 领域层（Domain Layer）

| 组件 | 职责 | 说明 |
|------|------|------|
| **聚合根** | 业务实体与行为 | IdentityIdentifier、ApplicationAccount、Application、WarningRecord |
| **值对象** | 不可变数据 | IdentifierType、IdentifierStatus、AccountStatus、BindingPurpose、WarningLevel |
| **仓储端口** | 数据访问接口 | IdentityIdentifierRepository、ApplicationAccountRepository |
| **领域服务** | 跨聚合业务逻辑 | ImpactAnalysisService、WarningService |
| **领域事件** | 业务事件通知 | IdentifierCreated、IdentifierBound、WarningTriggered |

### 4.4 基础设施层（Infrastructure Layer）

| 组件 | 职责 | 说明 |
|------|------|------|
| **Repository实现** | 数据持久化 | Room DAO实现 |
| **安全服务** | 密钥管理与加密 | DEK+KEK信封加密、Android Keystore集成 |
| **文件服务** | 数据导入导出 | JSON/CSV格式处理 |

---

## 五、OpenSpec 规格映射

OpenSpec 规格定义的需求如何映射到架构各层：

| OpenSpec 需求 | 接口层（`presentation`） | 应用层（`presentation/usecase`） | 领域层（`domain`） | 基础设施层（`data`） |
|--------------|--------|--------|--------|------------|
| 账号创建 | `AddAccountScreen` | `AddAccountUseCase` | `ApplicationAccount` 聚合 | `ApplicationAccountRepositoryImpl` |
| 绑定身份标识 | `BindingSelectionDialog` | `BindIdentifierUseCase` | `IdentifierBinding`、`BindingService` | `IdentifierBindingRepositoryImpl` |
| 停用预警 | `WarningListScreen` | `GetWarningListUseCase` | `WarningRecord`、`WarningService` | `WarningRecordRepositoryImpl` |
| 设置停用计划 | `ScheduleDeactivationScreen` | `ScheduleDeactivationUseCase` | `IdentityIdentifier.scheduleDeactivation()` | `IdentifierDeactivationRepositoryImpl` |

---

## 六、数据流示例

### 6.1 创建账户流程

```mermaid
sequenceDiagram
    participant UI as CreateAccountScreen
    participant VM as AccountViewModel
    participant UC as CreateAccountUseCase
    participant REPO as AccountRepository (端口)
    participant IMPL as AccountRepositoryImpl
    participant DB as SQLCipher

    UI->>VM: submit(accountInfo)
    VM->>UC: execute(accountInfo)
    UC->>UC: 创建Account实体
    UC->>REPO: save(account)
    REPO->>IMPL: save(account)
    IMPL->>DB: INSERT INTO application_account
    DB-->>IMPL: 返回ID
    IMPL-->>REPO: 返回Account
    REPO-->>UC: 返回Account
    UC-->>VM: AccountCreatedEvent
    VM-->>UI: 显示成功
```

### 6.2 预警触发流程

```mermaid
sequenceDiagram
    participant UC as ScheduleDeactivationUseCase
    participant CONTACT as Contact
    participant IMPACT as ImpactAnalysisService
    participant WARN as WarningService
    participant REPO as WarningRepository
    participant DB as SQLCipher

    UC->>CONTACT: scheduleDeactivation(date)
    CONTACT->>CONTACT: 更新plannedDeactTime
    UC->>IMPACT: analyzeImpact(contactId)
    IMPACT-->>UC: 返回受影响账户列表
    UC->>WARN: triggerWarning(contactId, accounts)
    WARN->>WARN: 计算WarningLevel
    WARN->>REPO: save(warningRecord)
    REPO->>DB: INSERT INTO warning_record
```

---

## 七、安全架构

### 7.1 DEK+KEK 信封加密

```mermaid
flowchart TD
    subgraph 用户层
        PWD[用户密码]
    end
    
    subgraph 密钥管理层
        KEK[KEK (256位)]
        DEK[DEK (256位)]
        direction LR
        PWD -->|PBKDF2| KEK
        KEK -->|AES-256-GCM| DEK
    end
    
    subgraph 存储层
        KEYSTORE[(Android Keystore)]
        DB[(SQLCipher数据库)]
        KEK -->|存储| KEYSTORE
        DEK -->|加密后存储| DB
        DEK -->|SQLCipher| DB
    end
```

### 7.2 安全模块职责

| 组件 | 职责 |
|------|------|
| **KeyManager** | KEK/DEK生成、存储、获取 |
| **EncryptionService** | AES-256-GCM加密/解密 |
| **PasswordValidator** | 密码强度验证 |
| **BiometricAuthenticator** | 指纹/面容验证 |

---

## 八、技术选型

| 分类 | 技术 | 理由 |
|------|------|------|
| **语言** | Kotlin | 现代 JVM 语言 |
| **UI** | Jetpack Compose + Material 3 | 声明式 UI |
| **数据库** | Room + SQLCipher | 数据库文件级加密 |
| **DI** | Hilt | 依赖注入 |
| **导航** | Navigation Compose | 标准化导航 |
| **后台任务** | WorkManager | 停用计划检查 |
| **密钥存储** | Android Keystore | 硬件级密钥保护 |

具体版本号以 [`hermes-android/gradle/libs.versions.toml`](../../hermes-android/gradle/libs.versions.toml) 为唯一权威来源；引入与升级规则见 [dependency-governance.md](../reference/dependency-governance.md)。

---

*文档版本: v1.1*
*创建日期: 2026-05-11*
*最后更新: 2026-05-11*