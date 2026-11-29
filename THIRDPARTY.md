# 第三方组件与许可

## 本仓库代码：纯 JDK，零第三方库

`src/` 全部是 JDK 标准 API，没有外部 jar、没有 Maven/Gradle 依赖：

- JSON 解析/序列化是手写的：`src/com/mclauncher/core/Json.java`（不引 Gson / Jackson）
- HTTP 下载是手写的：`src/com/mclauncher/core/Http.java`（不引 OkHttp / Apache HttpClient 之类）
- 界面是 Swing（JDK 自带）

本部分代码按 [LICENSE](LICENSE) 的 MIT 许可授权。

## 运行时下载 / 依赖的组件

以下组件**不在本仓库内、本项目也不重新分发**它们，只在运行时按需从各自官方渠道下载：

| 组件 | 用途 | 来源（源码引用处） | 许可 |
| --- | --- | --- | --- |
| Minecraft: Java Edition | 游戏本体：版本 JSON、客户端 jar、库、资源、native | Mojang 官方 `piston-meta.mojang.com` / `piston-data.mojang.com` / `libraries.minecraft.net`（`core/Config.java`、`core/Downloader.java`），或 BMCLAPI 镜像（`bmclapi2.bangbang93.com`，第三方国内镜像服务，bangbang93/bmclapi，开源） | Mojang EULA。**本项目只引用不重分发**，不提供游戏本体 |
| Fabric | Mod 加载器（meta 启动 profile + 库） | `meta.fabricmc.net/v2`、`maven.fabricmc.net`（`core/ModLoaderManager.java`、`core/Downloader.java`；境外慢时走 BMCLAPI 的 `/maven/` 代理） | 开源（fabricmc/fabric，fabric-loader 为 Apache-2.0） |
| Quilt | Mod 加载器 | `meta.quiltmc.org/v3`、Quilt maven（`core/ModLoaderManager.java`） | 开源（quiltmc/quilt-loader，Apache-2.0） |
| Forge | Mod 加载器（官方 installer 静默安装） | `files.minecraftforge.net`、`maven.minecraftforge.net`（`core/ModLoaderManager.java`、`core/Downloader.java`） | 开源（MinecraftForge，见其仓库 LICENSE） |
| NeoForge | Mod 加载器 | `maven.neoforged.net`（同上） | 开源（neoforged/NeoForge，见其仓库 LICENSE） |
| Temurin JRE（Eclipse Adoptium） | ① Linux 下系统完全没有 Java 时启动器自身的 JRE 21（`linux/run.sh`）；② Java 8 运行时（微软已停供，统一走 Adoptium，`core/JavaRuntime.java`） | `api.adoptium.net/v3/binary/latest/...` | 开源（OpenJDK 许可：GPLv2 with Classpath Exception），JetBrains/JVM 生态通用 |
| Microsoft OpenJDK | Java 11+ 运行时首选下载源（`core/JavaRuntime.java`，失败回落 Adoptium） | `aka.ms/download-jdk/microsoft-jdk-...` | 开源（OpenJDK：GPLv2 + Classpath Exception 的微软构建） |
| JetBrains Runtime (JBR) | 仅 Linux 原生 Wayland 需要（WLToolkit 只在 JBR 里提供），`XYC_UI=wayland` 或 `XYC_FORCE_NATIVE_WAYLAND=1` 且本地无 JBR 时才下载 | `cache-redirector.jetbrains.com/intellij-jbr/...`（`linux/run.sh`） | 可自由使用（JetBrains 发布，基于 OpenJDK） |
| authlib-injector | 皮肤站（Yggdrasil）外置登录的 `-javaagent` 注入器 | `authlib-injector.yushi.moe/artifact/latest.json`（`core/AuthlibInjector.java`）；启动时带 `-Dauthlibinjector.side=client`（`core/GameLauncher.java`） | 开源（authlib-injector 项目，见其仓库 LICENSE） |
| Modrinth | 整合包（`.mrpack`）搜索 / 下载 API | `api.modrinth.com/v2`（`core/ModpackManager.java`） | 服务条款见 Modrinth 官网；`mrpack` 格式本身由 Modrinth 定义 |
| LittleSkin / Blessing Skin 等皮肤站 | 外置皮肤站登录的后端，用户在界面里填 Yggdrasil API 地址（默认 `https://littleskin.cn/api/yggdrasil`，`ui/LauncherFrame.java`） | 用户自填 | 各自的站点/软件许可 |

## 注意

- 游戏文件（客户端 jar、库、资源）下载后按版本 JSON 的 sha1 校验；**Java 运行库和 authlib-injector 下载时没有哈希校验**，只靠 HTTPS 保证来源（取舍说明见 [SECURITY.md](SECURITY.md)）。
- BMCLAPI 是第三方镜像：选它意味着版本清单由镜像提供，介意就切回 mojang 官方源（`config.json` 的 `downloadMirror`）。
