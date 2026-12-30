package com.hermes.presentation.viewmodel

import com.hermes.domain.valueobject.IdentifierType
import com.hermes.presentation.usecase.identifier.IdentifierListItem

/**
 * 标识列表筛选条件（搜索词 + 类型筛选）
 */
data class IdentifierListFilterCriteria(
    val searchQuery: String = "",
    val identifierType: IdentifierType? = null
) {
    val isActive: Boolean
        get() = identifierType != null || searchQuery.trim().isNotEmpty()

    fun withIdentifierType(type: IdentifierType?): IdentifierListFilterCriteria =
        copy(identifierType = type)

    fun withSearchQuery(query: String): IdentifierListFilterCriteria =
        copy(searchQuery = query)
}

/**
 * 标识列表纯过滤逻辑（无 Android 依赖，可直接 JVM 单元测试）
 */
object IdentifierListFilter {

    fun apply(
        items: List<IdentifierListItem>,
        criteria: IdentifierListFilterCriteria
    ): List<IdentifierListItem> {
        val query = criteria.searchQuery.trim()
        return items.filter { item ->
            matchesType(item, criteria.identifierType) && matchesQuery(item, query)
        }
    }

    private fun matchesType(item: IdentifierListItem, type: IdentifierType?): Boolean =
        type == null || item.identifier.type == type

    private fun matchesQuery(item: IdentifierListItem, query: String): Boolean =
        query.isEmpty() ||
            item.identifier.value.contains(query, ignoreCase = true) ||
            item.identifier.remark?.contains(query, ignoreCase = true) == true
}
