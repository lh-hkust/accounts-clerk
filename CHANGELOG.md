# Changelog

Hermes 的所有用户可感知变更记录于此。

格式遵循 [Keep a Changelog 1.1.0](https://keepachangelog.com/zh-CN/1.1.0/) 与 [SemVer 2.0.0](https://semver.org/lang/zh-CN/)；条目写法与归档规则见 [docs/reference/release-policy.md](docs/reference/release-policy.md) 第 3 节。

## [Unreleased]

### Added

### Changed

### Fixed

### Security

### Deprecated

### Removed

## [0.1.0] - 2026-12-30

首个正式版本，提供本地优先的身份标识与多因子认证组件管理 MVP。

### Added

- 管理手机号、邮箱身份标识（默认全文显示），支持设置停用时间与停用原因。
- 管理应用账户与身份标识绑定关系（登录、验证、找回等用途），并分析标识停用对账户的影响范围。
- 停用前自动触发分级预警，提供预警列表与快捷处理入口、首页概览。
- 验证渠道列表支持按类型筛选（全部 / 手机号 / 邮箱），与搜索、状态筛选组合使用；筛选无结果与空列表给出区分提示。
- 支持本地加密数据管理（SQLCipher + Android Keystore），以及加密安全导出 / 明文 JSON 导出与导入。

### Changed

- 建立面向 Coding Agent 与社区开发者的治理规范、Diátaxis 文档结构与统一质量门禁。
