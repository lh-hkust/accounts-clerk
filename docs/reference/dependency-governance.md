# Hermes - 依赖治理规范

> **依赖治理唯一权威来源（SSOT）**：版本来源、引入原则、升级风险分层、废弃/高危处置与豁免台账。
> 依赖检查脚本契约见 [scripts.md](scripts.md)；依赖变更的分支与提交规则见 [git-workflow.md](git-workflow.md)。

## 1. 最小必要依赖原则

- 优先使用 JDK / Android SDK / Kotlin 标准库已有能力；只有确实需要且能说明收益时才引入新库。
- 加密与密钥管理沿用现有 `SQLCipher + Android Keystore + AES-256-GCM + PBKDF2-HMAC-SHA256` 方案；日志不引入第三方库（见 [logging-spec.md](logging-spec.md)）。
- 同一职责不并存多个库；引入前在 PR 描述中写明用途、维护活跃度、许可证、传递依赖数量与退出成本。
- 测试依赖与运行依赖分开声明（`testImplementation` / `androidTestImplementation` / `debugImplementation`），不把测试库带入 release。

## 2. 唯一版本来源（SSOT）

`hermes-android/gradle/libs.versions.toml` 是所有第三方库与 Gradle plugin 版本的**唯一来源**：

- 所有 `build.gradle.kts` 必须通过 `alias(libs.plugins.*)`、`libs.*` 或 `platform(libs.*)` 引用，**禁止硬编码第三方库/plugin 版本号**，禁止动态版本、`+` 与 `-SNAPSHOT`。
- 版本目录中的 `[versions]` 集中声明，`[libraries]` 只写 `version.ref`；由 Compose BOM 管理的库不要单独再覆盖版本。
- `hermes-android/gradle/wrapper/gradle-wrapper.properties` 独立固定 Gradle 发行版（当前为 `8.11.1`，官方发行源），与 AGP 对齐策略见第 4 节；wrapper jar 一并纳入版本控制。
- `compileSdk` / `targetSdk` / `buildToolsVersion` / `jvmTarget` 属平台与工具链配置，分别在模块 `build.gradle.kts` 中统一对齐，不写入依赖版本判断。
- `scripts/deps-audit.sh` 对以上规则做静态检查，违反即失败（参数与退出码见 [scripts.md](scripts.md)）。

## 3. 升级触发条件

| 触发 | 说明 |
|------|------|
| Dependabot PR | `.github/dependabot.yml` 每周一 09:00 检查 `gradle`（`/hermes-android`，前缀 `deps`）与 `github-actions`（`/`，前缀 `ci`），按风险分层评估后再合并 |
| 安全公告 / 高危漏洞 | 涉及加密、SQLCipher、Room、Hilt、序列化或 CI action 时优先处理 |
| 构建或编译失败 | AGP / Kotlin / KSP / Gradle 不兼容、SDK 升级、弃用 API 移除 |
| 功能需要 | 新能力必须依赖目标库且现版本不支持 |

不因「版本较新」批量升级；每次 PR 只处理同一风险家族的升级，便于定位回归。GitHub Actions 继续按 commit SHA 固定版本（现状见 `.github/workflows/*.yml`）。

## 4. 风险分层与工具链对齐

| 层级 | 典型范围 | 处理要求 |
|------|----------|----------|
| PATCH | `x.y.z → x.y.(z+1)` | 低风险；`deps-audit.sh` + `gate.sh` 通过即可合入 |
| MINOR | `x.y → x.(y+1)` | 中风险；需跑单元测试、检查 API 变更与传递依赖，PR 说明影响面 |
| MAJOR | `x → (x+1)` 或 BOM 年度升级 | 高风险；需单独评估迁移成本、回滚方案与发布影响，必要时人类确认 |

**AGP-Kotlin-KSP-Gradle 必须成组对齐**，不得只升其中一个：

- KSP 版本前缀必须与 Kotlin 版本一致（当前 `kotlin = 2.1.0`、`ksp = 2.1.0-1.0.29`）。
- `com.android.application` / `com.android.library` 共用 `agp`，`org.jetbrains.kotlin.plugin.compose` 与 Kotlin 共用 `kotlin`。
- 升级 AGP 时同步核对 Gradle wrapper 与 `compileSdk` / `buildToolsVersion`；以官方兼容矩阵为准，先在独立 worktree 验证再合入。
- 依赖升级若改变可观察行为，按 [release-policy.md](release-policy.md) 第 3 节在 `CHANGELOG.md` 留记录。

## 5. 废弃 / 过时 / 高危组件处置

1. `scripts/deps-audit.sh` 识别过时、废弃或高危组件并输出提示；先判断是否影响发布产物与安全边界。
2. 可立即升级的按第 4 节风险分层走 Dependabot 或独立 `build/` 分支。
3. 短期无法升级的必须登记到**第 6 节豁免台账**，写明理由、影响范围、缓解措施与复审条件；无台账条目不得长期忽略告警。
4. 高危组件涉及用户认证、加密或数据库时，不得无限期豁免，需给出明确修复期限。

## 6. 豁免台账（SSOT）

当前无已批准豁免。新增条目须使用下表格式，一条一行并附 PR 链接；复审条件到期未复审则自动失效、须重新申请。

| 组件 / 版本 | 告警类型 | 豁免理由 | 缓解措施 | 复审条件 | 登记日期 |
|-------------|----------|----------|----------|----------|----------|
| （暂无） | - | - | - | - | - |

## 7. 当前配置需关注的事实（仅记录，不擅自改版本）

- 当前已按 AGP 8.9.x 官方要求对齐为 `agp = 8.9.1` + Gradle wrapper `8.11.1` + CI JDK 17。Gradle 8.11.1 不支持在 JDK 25 上运行（Gradle 兼容矩阵要求 Java 25 配 Gradle 9.1.0+），本机使用 JDK 21 构建；后续升级应以官方兼容矩阵成组对齐 AGP、Gradle、Kotlin/KSP 与 JDK，不得单独升级其一。
- `kotlin = 2.1.0` 与 `ksp = 2.1.0-1.0.29` 为配套版本，`org.jetbrains.kotlin.plugin.compose` 同用 `kotlin`；升级 Kotlin 时必须同步更新 KSP。
- `androidx-compose-bom = 2024.06.00` 已应用，但 `androidx-material3` 另行声明 `version.ref = "material3"`（`1.2.1`），显式版本会覆盖 BOM 管理值，存在与 BOM 内 Compose 组件版本错配的隐患，后续应统一由 BOM 管理。
- `settings.gradle.kts` 以 `mavenLocal()` → `google()` → `mavenCentral()` → `gradlePluginPortal()` 为优先顺序，Aliyun 镜像仅作受限网络回退；依赖解析失败时先核对优先仓库与镜像可用性，勿为单次 CI 失败随意调整版本。
