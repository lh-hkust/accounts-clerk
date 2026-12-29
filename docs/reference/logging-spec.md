# Hermes - 日志规范

> **日志唯一权威来源（SSOT）**：日志封装、级别、格式、强制脱敏、构建裁剪与建议事件清单。
> 当前事实：`hermes-android` 为 Android/Kotlin 项目，尚未引入第三方日志库；`domain` 是纯 Kotlin JVM 模块，不依赖 Android SDK。UI 显示策略（身份标识值默认全文显示）以 [domain-terms.md](domain-terms.md) 为权威，与日志脱敏是两回事；异常分层与抛出方式见 [exception-handling.md](exception-handling.md)，依赖引入原则见 [dependency-governance.md](dependency-governance.md)。

## 1. 统一薄封装

不引入第三方日志库，在 Android 模块（`data` 或 `presentation`）提供单一薄封装 `HermesLogger`，底层使用 `android.util.Log`；业务代码禁止直接调用 `android.util.Log` 或 `println`。

```kotlin
object HermesLogger {
    private const val TAG = "Hermes"

    fun v(event: String, vararg fields: Pair<String, Any?>) =
        log(Log.VERBOSE, event, *fields)

    fun d(event: String, vararg fields: Pair<String, Any?>) =
        log(Log.DEBUG, event, *fields)

    fun i(event: String, vararg fields: Pair<String, Any?>) =
        log(Log.INFO, event, *fields)

    fun w(event: String, vararg fields: Pair<String, Any?>, cause: Throwable? = null) =
        log(Log.WARN, event, *fields, cause = cause)

    fun e(event: String, vararg fields: Pair<String, Any?>, cause: Throwable? = null) =
        log(Log.ERROR, event, *fields, cause = cause)

    private fun log(
        level: Int,
        event: String,
        vararg fields: Pair<String, Any?>,
        cause: Throwable? = null
    ) {
        if (!BuildConfig.DEBUG && level <= Log.DEBUG) return
        val payload = fields.joinToString(" ") { (k, v) -> "$k=${v ?: "null"}" }
        val message = "event=$event $payload"
        when (level) {
            Log.VERBOSE -> Log.v(TAG, message)
            Log.DEBUG -> Log.d(TAG, message)
            Log.INFO -> Log.i(TAG, message)
            Log.WARN -> Log.w(TAG, message, cause)
            Log.ERROR -> Log.e(TAG, message, cause)
        }
    }
}
```

`domain` 层保持纯 Kotlin、不写日志：不变量与加解密失败通过异常向上报告，由 `data`/`presentation` 层按 [exception-handling.md](exception-handling.md) 记录日志并转成用户提示。

## 2. 级别使用

| 级别 | 用途 | 示例 |
|------|------|------|
| `VERBOSE` | 高频细节，仅本地调试 | 单条 DAO 查询命中行数、卡片手势位移采样 |
| `DEBUG` | 开发期流程追踪 | 进入某个 screen、UseCase 参数摘要（已脱敏） |
| `INFO` | 关键业务动作成功 | 数据库解锁成功、导出完成、迁移成功 |
| `WARN` | 可恢复的异常与降级 | 密码校验失败、WorkManager 重试、豁免生效 |
| `ERROR` | 影响用户操作或数据安全的失败 | DEK 解密失败、导入文件损坏、迁移失败 |

`WARN`/`ERROR` 可携带 `cause` 供 logcat/R8 保留的异常栈排查；用户可见 UI 永远不展示异常堆栈（见 [exception-handling.md](exception-handling.md)）。

## 3. 结构化英文消息与字段风格

- event 名、字段名与消息一律 **English**，`event=<snake_case>` 开头，其余字段用 `key=value` 空格分隔，不拼接自然语言长句。
- 字段名用 `lowerCamelCase` 或 `snake_case` 保持一致（建议 `snake_case`）；布尔值用 `true`/`false`，数量用整数，耗时用 `duration_ms=<n>`，结果用 `result=ok|failed`，失败原因用分类码 `reason=<CODE>` 而非原始异常文本。
- 示例（已脱敏、可直接落地）：

```text
event=db_unlock result=ok password_mode=true duration_ms=42
event=export_completed format=hexport encrypted=true record_count=18 duration_ms=137
event=decrypt_failed reason=BAD_PASSWORD_OR_CORRUPTED identifier_id=7
```

## 4. 强制脱敏清单

**任何级别（含 VERBOSE/DEBUG）均禁止输出以下原始值**，包括直接打印、拼接进消息、作为 `cause` 文本或写入崩溃报告字段：

| 类别 | 具体对象 | 允许的替代写法 |
|------|----------|----------------|
| 身份标识值 | 邮箱、手机号及未来设备绑定认证器标识的 `value`；账户标识 `accountIdentifier` | `identifier_type=EMAIL value=<redacted>`；需关联时可记 `identifier_id` 或截断哈希，禁止原文与前后缀片段 |
| 密码 | 用户访问密码、导出文件密码、新旧密码 | `password=<redacted>`，仅记录 `password_mode=true|false`、`reason=PASSWORD_MISMATCH` |
| 密钥 / Keystore | DEK、KEK、PBKDF2/HKDF 派生密钥、盐、IV、密文、Base64 密钥串、Keystore alias 对应的密钥材料 | `key_alias=<redacted>`（固定别名字符串可写 `kek_alias=hermes_kek_key`，绝不写密钥字节）、`dek=<redacted>` |
| 导出明文 | `.hexport` 解压/解密后的 JSON、导出的账号与绑定明细 | `record_count=<n>`、`byte_size=<n>`，不打印内容片段 |
| Token | 认证 token、恢复码、临时凭证、签名相关密钥 | `token=<redacted>` |

特别注意：APP UI 中身份标识值默认**全文显示**（见 [domain-terms.md](domain-terms.md) 第 1.2 节），但这不意味着可以写进日志；日志可能进入系统 logcat、崩溃上报或他人可读取的调试材料，必须独立脱敏。

**禁止**：`println`、`System.out.print*`、裸 `Log.*`、把 `e.stackTraceToString()` 拼进 `Toast`/`Snackbar`/`Text` 等用户可见 UI、在日志中输出完整请求体或数据库行。

## 5. Release 构建裁剪

- `app/build.gradle.kts` 的 release 构建已开启 `isMinifyEnabled = true` 与 `isShrinkResources = true`；`HermesLogger` 在 release 下于入口处丢弃 `VERBOSE`/`DEBUG`，由 R8 内联后消除对应调用与字符串常量。
- 所以 `VERBOSE`/`DEBUG` 不可承载任何业务必需逻辑（如状态写入、异常转换），只能记录诊断信息；`WARN`/`ERROR` 保留在 release，但仍受第 4 节脱敏约束。

## 6. 建议事件清单

| 领域 | 事件名 | 建议字段 |
|------|--------|----------|
| 认证 | `db_unlock_succeeded` / `db_unlock_failed` / `password_changed` | `result`, `password_mode`, `reason`, `duration_ms` |
| 加密 | `dek_initialized` / `dek_unwrap_failed` / `keystore_key_generated` | `result`, `kek_alias`, `reason` |
| 导入导出 | `export_started` / `export_completed` / `import_started` / `import_completed` / `import_failed` | `format`, `encrypted`, `record_count`, `byte_size`, `reason`, `duration_ms` |
| 预警 | `warning_triggered` / `warning_handled` | `warning_type`, `warning_level`, `identifier_id`, `affected_count` |
| 数据库迁移 | `db_migration_started` / `db_migration_completed` / `db_migration_failed` | `from_version`, `to_version`, `duration_ms`, `reason` |

新增事件沿用同一 `key=value` 风格，且字段不得突破第 4 节脱敏清单。
