# Hermes - 异常管理规范

> **异常分层与映射唯一权威来源（SSOT）**：异常分类、跨层映射、禁止吞异常、用户提示与 cause 链要求。
> 日志级别与脱敏规则见 [logging-spec.md](logging-spec.md)；UI 显示策略见 [domain-terms.md](domain-terms.md)；Kotlin 编码规约见 [coding-conventions.md](coding-conventions.md)。

## 1. 现状事实与目标

当前代码已有清晰约定：`domain` 服务接口普遍以 `IllegalArgumentException` 表示不变量违规，`KeyManagementService` / `KeyManagementServiceImpl` / `CryptoExportService` 以 `SecurityException` 表示密钥未初始化、密码错误或解密失败，`DataCompressionService.decompress` 失败时抛 `IllegalArgumentException` 并保留 `cause`。待规范化的点集中在：`KeyManagementServiceImpl.clearKeys()` 中 `catch (e: Exception)` 忽略 Keystore 删除失败、`DeactivationCheckWorker` 对全部异常直接 `Result.retry()`、以及多个 ViewModel 将 `e.message` 或 `SQLiteConstraintException.message` 直接拼入 UI 错误文案。本规范给出统一分层，源码按此渐进收敛，不要求一次性改写。

## 2. 异常分层与映射

| 类别 | 规范表示 | 典型触发 | 归属层 | 用户提示方向 |
|------|----------|----------|--------|--------------|
| 领域不变量 | `IllegalArgumentException` | 标识重复、绑定用途为空、非法状态转换、删除仍有绑定的标识 | `domain` 抛出，`presentation` 映射 | 指出冲突或非法输入，并给出可执行的修正动作 |
| 加密 / 密钥 | `SecurityException` | 密钥未初始化、缺少密码、密码错误、DEK 解封失败、导出容器解密失败 | `domain` 契约 + `data` 实现抛出，`presentation` 映射 | 提示解锁/密码错误或数据损坏，不透露密钥细节 |
| 持久化 | `HermesPersistenceException`（建议引入，包装 Room/SQLCipher 异常并保留 `cause`） | `SQLiteConstraintException`、数据库损坏、迁移失败 | `data` 统一映射抛出 | 提示本地存储操作失败、请重试或检查空间 |
| 导入导出格式 | `ImportFormatException`（建议引入，包装解析/解压/版本不兼容并保留 `cause`） | `.hexport` 头不符、JSON 解析失败、解压失败、格式版本不支持 | `domain`/`data` 抛出，`presentation` 映射 | 提示文件不受支持或已损坏，建议核对来源 |
| UI 状态 | `OperationState.Error` / 用户消息对象（含 `reason` 与 `actionableMessage`） | 上述所有异常在 ViewModel 的收敛结果 | `presentation` | 只展示可操作文案，绝不展示异常对象 |

映射原则：**下层不吞、中层不泄、上层可操作**。每跨一层若需要包装，必须用 `throw NewException("<English reason>", cause)` 保留原始 `cause` 链；不得用 `IllegalStateException("...")` 覆盖根因。

## 3. 分层规则

### 3.1 domain

- 用 `require(...)` / `check(...)` 或显式 `throw IllegalArgumentException("<English invariant reason>")` 表达不变量，消息用英文、不得包含标识值等敏感数据。
- 加解密与密钥操作失败统一抛 `SecurityException("<English reason>", cause)`；`CryptoExportService.decrypt` 现有做法（捕获 JCE 异常并包装为 `SecurityException` 且传入 `cause`）即范式。
- 不为「方便调用方」吞掉异常返回 `null` 或空集合；预期内「不存在」用可空返回（如 `getAccountById`），失败用异常。

### 3.2 data

- Room / SQLCipher / Keystore 抛出底层异常时，在仓储或安全实现边界映射为第 2 节的目标类型并保留 `cause`，禁止向上透传裸 `SQLiteConstraintException.message`（可能含表字段或数据片段）。
- 清理类容错必须限定范围并记录：例如 `clearKeys()` 删除 Keystore alias 失败时允许继续，但须 `HermesLogger.w(...)` 记录事件与 `cause`，不得空 `catch`；日志字段遵守 [logging-spec.md](logging-spec.md)。
- 事务中失败必须回滚并保持数据一致，不得只捕获不处理。

### 3.3 presentation / ViewModel / WorkManager

- ViewModel 必须先按具体类型捕获（`IllegalArgumentException`、`SecurityException`、`HermesPersistenceException`、`ImportFormatException`），最后才用 `catch (e: Exception)` 兜底；兜底分支须记录日志并给出通用可操作提示。
- 向用户展示的文案必须是不含堆栈、不含原始 `e.message`、不含敏感明文的可操作句子（例如「密码错误或文件已损坏，请确认密码后重试」）。
- `DeactivationCheckWorker` 等后台任务捕获异常后须记录 `cause` 再决定 `Result.retry()` 或 `Result.failure()`；不可对所有异常一律静默重试。

## 4. 禁止清单

| 禁止 | 正确做法 |
|------|----------|
| 空 `catch` 或只写 `e.printStackTrace()` | 按第 3 节记录 `HermesLogger.w/e(..., cause = e)`，或包装后抛出并保留 `cause` |
| `catch (e: Exception)` 后返回默认值假装成功 | 明确映射为失败状态或抛出对应类别异常 |
| UI 展示 `e.stackTraceToString()`、`e.message` 或 `SQLiteConstraintException.message` | 映射为固定可操作文案；诊断信息只进日志 |
| 包装异常时丢弃 `cause`（`throw SecurityException("failed")`） | `throw SecurityException("Decryption failed", e)` |
| 在异常消息里写入标识值、密码、密钥或导出明文 | 用分类码与 ID，遵守 [logging-spec.md](logging-spec.md) 脱敏清单 |

## 5. Kotlin 示例

```kotlin
// domain：不变量与加密失败，消息英文且不含敏感值，保留 cause
fun decrypt(ciphertext: ByteArray, key: ByteArray, iv: ByteArray): ByteArray {
    require(key.size == 32) { "Key must be 32 bytes" }
    return try {
        cipher.doFinal(ciphertext)
    } catch (e: GeneralSecurityException) {
        throw SecurityException("Decryption failed: password incorrect or file corrupted", e)
    }
}

// data：底层持久化异常映射到统一类型，保留 cause
override suspend fun insert(account: ApplicationAccountEntity) {
    try {
        accountDao.insert(account)
    } catch (e: SQLiteConstraintException) {
        throw HermesPersistenceException("Failed to persist account: constraint violation", e)
    }
}

// presentation：ViewModel 将异常转为可操作 UI 状态，不暴露原始异常
private fun handleFailure(e: Exception) {
    HermesLogger.e(
        "account_operation_failed",
        "reason" to (e::class.simpleName ?: "Unknown"),
        cause = e
    )
    _operationState.value = OperationState.Error(
        when (e) {
            is IllegalArgumentException -> "请检查输入：该账号标识已存在或状态不可转换。"
            is SecurityException -> "解锁失败，请确认密码后重试。"
            is HermesPersistenceException -> "本地保存失败，请重试；若持续失败请检查设备存储空间。"
            is ImportFormatException -> "文件格式不受支持或已损坏，请核对导入文件。"
            else -> "操作失败，请稍后重试。"
        }
    )
}
```
