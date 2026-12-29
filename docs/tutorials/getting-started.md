# 快速上手：第一次构建 Hermes

> 本教程只带你走通**从零到成功产出 APK** 的操作路径。环境之外的分支、提交、门禁与依赖规则请查 Reference：[scripts.md](../reference/scripts.md)、[git-workflow.md](../reference/git-workflow.md)、[dependency-governance.md](../reference/dependency-governance.md)、[release-policy.md](../reference/release-policy.md)。

Hermes 是本地优先的 Android 账号与多因子认证组件管理工具（SQLCipher + Android Keystore 加密，DDD 分层 `app / presentation / domain / data`）。本教程面向开发者，产出为本机可安装的 debug APK。

## 1. 前置条件

| 依赖 | 要求 | 核对方式 |
|------|------|----------|
| Git | 已安装并可执行 | `git --version` |
| JDK | 17 或 21（CI 用 17；Gradle 8.11.1 与 Kotlin 2.1.0 不支持 JDK 25，本机建议 JDK 21；项目 `jvmTarget = 17`） | `java -version` |
| Android SDK | 已安装 `platforms;android-36`、`build-tools;37.0.0`，并配置 `ANDROID_HOME` 或 `ANDROID_SDK_ROOT` | Android Studio SDK Manager 或 `sdkmanager --list_installed` |
| Gradle wrapper | 仓库内置 `hermes-android/gradlew` 与 `gradle-wrapper.jar`（Gradle `8.11.1`，官方发行源） | 无需单独安装 Gradle |
| Windows 命令行 | Git Bash（运行 `.sh`）或 CMD（运行 `scripts\build-local.cmd`） | `bash --version` |

建议 Android Studio 用于查看 Compose 预览与设备调试，但不是命令行构建的硬性依赖。

## 2. 成功路径（依次执行）

在仓库根目录执行：

```bash
# 1) 环境检查：git、JDK 17+、Android SDK、gradlew
./scripts/env-check.sh

# 2) 预热/下载 Gradle 依赖（离线且缓存已就绪时加 --offline）
./scripts/install-deps.sh

# 3) 完整门禁：env-check、deps-audit、test、assembleDebug
./scripts/gate.sh

# 4) 本地构建 debug APK（arm64 设备）；Windows 用 scripts\build-local.cmd -t debug -a arm64
./scripts/build-local.sh -t debug -a arm64
```

成功时输出 `Build completed successfully!`，APK 位于 `hermes-android/app/build/outputs/apk/debug/`（默认 ABI 为 `both`，会按 `splits.abi` 生成 `arm64-v8a` 与 `x86` 独立 APK；`-a both` 构建两者）。

如需本地试跑 release 构建而不配置签名：

```bash
./scripts/build-local.sh -t release -s
```

`-s` / `--skip-signing` 会用 debug 签名代替 release 签名，**仅用于本地验证，不可作为发布产物**。正式签名与发版条件见 [release-policy.md](../reference/release-policy.md)。

## 3. 常见失败排查

| 现象 | 原因与处理 |
|------|------------|
| `env-check.sh` 返回 `1`，提示 JDK 版本不足 | 安装 JDK 17+ 并正确设置 `JAVA_HOME`，重新打开终端 |
| 提示找不到 Android SDK 或缺少 `android-36` / `37.0.0` | 设置 `ANDROID_HOME`/`ANDROID_SDK_ROOT`，通过 SDK Manager 安装对应 platform 与 build-tools |
| `gradlew` 无法执行或 wrapper 下载超时 | 确认 `hermes-android/gradlew` 有执行权限（`chmod +x`）；检查网络与官方发行源可达性（`gradle-wrapper.properties` 的 `networkTimeout=10000`）；受限网络可临时改用 Aliyun 镜像，勿提交该本地改动 |
| `install-deps.sh` 依赖拉取失败 | 检查网络与 `settings.gradle.kts` 中的镜像配置；缓存已完整时改用 `./scripts/install-deps.sh --offline` |
| `gate.sh` 在 `test` 或 `assembleDebug` 环节失败 | 按输出定位源码问题；可在 `hermes-android` 下单独跑 `./gradlew test`、`./gradlew assembleDebug` 复现，修复后重跑完整门禁，**不要跳过门禁** |
| `gradlew` 报 Java 版本不兼容 | 已对齐 AGP 8.9.1 + Gradle 8.11.1 + CI JDK 17；本机 JDK 25 需切换到 JDK 17/21（见 [dependency-governance.md](../reference/dependency-governance.md) 第 7 节），勿私自改版本目录 |
| `preflight.sh` 提示不允许在 `main` 上操作 | 切到独立 worktree 再开发，步骤见 [work-with-worktrees.md](../how-to/work-with-worktrees.md) |
| `-a arm64` 仍产出两个 ABI 的 APK | `build-local.sh` 传入 `-PabiOverride`，但 `app/build.gradle.kts` 未消费该参数，`splits.abi` 仍按 `arm64-v8a` 与 `x86` 拆分；从输出目录选取所需 APK 即可 |
| Windows 执行 `.sh` 报命令不存在或路径异常 | 在 Git Bash 中运行 `.sh`；纯 CMD 环境改用 `scripts\build-local.cmd`，参数一致 |

## 4. 下一步

- 开始一个功能或修复：[work-with-worktrees.md](../how-to/work-with-worktrees.md) → [git-workflow.md](../reference/git-workflow.md)
- 查看全部脚本参数：[scripts.md](../reference/scripts.md)
- 了解日志、异常与依赖约束：[logging-spec.md](../reference/logging-spec.md)、[exception-handling.md](../reference/exception-handling.md)、[dependency-governance.md](../reference/dependency-governance.md)
