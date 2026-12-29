package com.hermes.presentation.viewmodel

import com.hermes.domain.model.IdentityIdentifier
import com.hermes.domain.valueobject.IdentifierStatus
import com.hermes.domain.valueobject.IdentifierType
import com.hermes.presentation.usecase.identifier.IdentifierListItem
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant

/**
 * 标识列表筛选纯 JVM 单元测试（不依赖 Android 框架）
 */
class IdentifierListFilterTest {

    private val now = Instant.parse("2026-01-01T00:00:00Z")

    private val items = listOf(
        item(id = 1L, type = IdentifierType.PHONE, value = "13812345678", remark = "主用手机"),
        item(id = 2L, type = IdentifierType.EMAIL, value = "alice@example.com", remark = "工作邮箱"),
        item(id = 3L, type = IdentifierType.EMAIL, value = "bob@example.org", remark = "备用邮箱"),
        item(id = 4L, type = IdentifierType.PHONE, value = "13900001111", remark = "example 备注", status = IdentifierStatus.DEACTIVATED)
    )

    @Test
    fun `shouldReturnAllItemsWhenNoTypeFilterAndEmptySearch`() {
        val result = IdentifierListFilter.apply(items, IdentifierListFilterCriteria())

        assertEquals(items, result)
    }

    @Test
    fun `shouldReturnOnlyEmailItemsWhenEmailTypeSelected`() {
        val result = IdentifierListFilter.apply(items, IdentifierListFilterCriteria(identifierType = IdentifierType.EMAIL))

        assertEquals(listOf(2L, 3L), result.ids())
    }

    @Test
    fun `shouldReturnOnlyPhoneItemsWhenPhoneTypeSelected`() {
        val result = IdentifierListFilter.apply(items, IdentifierListFilterCriteria(identifierType = IdentifierType.PHONE))

        assertEquals(listOf(1L, 4L), result.ids())
    }

    @Test
    fun `shouldCombineTypeFilterAndSearchQuery`() {
        val result = IdentifierListFilter.apply(
            items,
            IdentifierListFilterCriteria(searchQuery = "EXAMPLE", identifierType = IdentifierType.EMAIL)
        )

        assertEquals(listOf(2L, 3L), result.ids())
    }

    @Test
    fun `shouldMatchRemarkWhenCombiningTypeFilterAndSearchQuery`() {
        val result = IdentifierListFilter.apply(
            items,
            IdentifierListFilterCriteria(searchQuery = "主用", identifierType = IdentifierType.PHONE)
        )

        assertEquals(listOf(1L), result.ids())
    }

    @Test
    fun `shouldPreserveSearchQueryWhenSwitchingTypeFilter`() {
        val criteria = IdentifierListFilterCriteria(searchQuery = "example", identifierType = IdentifierType.EMAIL)

        val phoneCriteria = criteria.withIdentifierType(IdentifierType.PHONE)

        assertEquals("example", phoneCriteria.searchQuery)
        assertEquals(IdentifierType.PHONE, phoneCriteria.identifierType)
        assertEquals(listOf(4L), IdentifierListFilter.apply(items, phoneCriteria).ids())
    }

    @Test
    fun `shouldPreserveTypeFilterWhenUpdatingSearchQuery`() {
        val criteria = IdentifierListFilterCriteria(identifierType = IdentifierType.EMAIL)

        val searchedCriteria = criteria.withSearchQuery("备用")

        assertEquals(IdentifierType.EMAIL, searchedCriteria.identifierType)
        assertEquals("备用", searchedCriteria.searchQuery)
        assertEquals(listOf(3L), IdentifierListFilter.apply(items, searchedCriteria).ids())
    }

    @Test
    fun `shouldResetOnlyTypeWhenSelectingAllTypes`() {
        val criteria = IdentifierListFilterCriteria(searchQuery = "example", identifierType = IdentifierType.EMAIL)

        val allTypesCriteria = criteria.withIdentifierType(null)

        assertEquals("example", allTypesCriteria.searchQuery)
        assertEquals(null, allTypesCriteria.identifierType)
        assertEquals(listOf(2L, 3L, 4L), IdentifierListFilter.apply(items, allTypesCriteria).ids())
    }

    @Test
    fun `shouldReturnEmptyListWhenNoItemMatchesTypeAndSearch`() {
        val result = IdentifierListFilter.apply(
            items,
            IdentifierListFilterCriteria(searchQuery = "not-found", identifierType = IdentifierType.PHONE)
        )

        assertTrue(result.isEmpty())
    }

    @Test
    fun `shouldReportFilterActiveWhenTypeFilterOrSearchPresent`() {
        assertTrue(IdentifierListFilterCriteria(identifierType = IdentifierType.PHONE).isActive)
        assertTrue(IdentifierListFilterCriteria(searchQuery = "  alice  ").isActive)
        assertTrue(IdentifierListFilterCriteria(searchQuery = "a", identifierType = IdentifierType.EMAIL).isActive)
    }

    @Test
    fun `shouldReportNoFilterActiveWhenAllTypesAndBlankSearch`() {
        assertFalse(IdentifierListFilterCriteria().isActive)
        assertFalse(IdentifierListFilterCriteria(searchQuery = "   ", identifierType = null).isActive)
    }

    private fun item(
        id: Long,
        type: IdentifierType,
        value: String,
        remark: String? = null,
        status: IdentifierStatus = IdentifierStatus.ACTIVE
    ): IdentifierListItem {
        return IdentifierListItem(
            identifier = IdentityIdentifier(
                id = id,
                type = type,
                value = value,
                status = status,
                remark = remark,
                createdAt = now,
                updatedAt = now
            ),
            boundAccountCount = 0
        )
    }

    private fun List<IdentifierListItem>.ids(): List<Long> = map { it.identifier.id!! }
}
