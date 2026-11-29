# xyc Launcher

**中文** | [English](README.en.md)

![Build](https://github.com/xyc-launcher/Launcher/actions/workflows/build.yml/badge.svg)
![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)
![Version](https://img.shields.io/badge/version-1.0.6ProMax-green.svg)

一个极简、绿色便携的 Minecraft Java 版启动器。**Windows 和 Linux 都能用**，核心是跨平台的 Java/Swing 程序，按游戏版本要求自动配好运行时。

仅支持 Minecraft: Java Edition。

## 文档索引

| 文档 | 内容 |
| --- | --- |
| [USAGE.md](USAGE.md) | 使用说明：config.json 字段、离线账号、加载器、Java 选择、安全提示、常见问题 |
| [HANDOFF.md](HANDOFF.md) | 维护者交接：架构总览、构建方式、CI 流程、发布流程、已知问题、发布包拆解、Wayland 细节 |
| [THIRDPARTY.md](THIRDPARTY.md) | 第三方组件与许可（本仓库零第三方库，运行时依赖清单） |
| [CONTRIBUTING.md](CONTRIBUTING.md) | 报 bug / 提 PR |
| [SECURITY.md](SECURITY.md) | 安全策略与漏洞报告 |

## 下载与运行

### Windows

| 版本 | 体积 | 文件 |
| --- | --- | --- |
| 64 位（推荐） | 9 MB | `xyc.Launcher.v1.0.6.exe` |
| 32 位 | 9 MB | `xyc.Launcher.32bit.v1.0.6.exe` |

- 系统：Windows + .NET Framework 4.x（Win10 / Win11 自带，不用另装）
- Java：不用手动装。依次在 `JAVA_HOME`、注册表、`.minecraft\runtime`、`PATH` 里找，找不到就自动下载对应版本并解压
- 配置：双击即开，设置写在 exe 同目录的 `config.json`
- Release 版另有自动更新、P2P 局域网分发、证书回落（仅 Windows），说明见 [USAGE.md](USAGE.md)

### Linux

绿色便携，把整个文件夹放到任意位置即可运行，配置写在同目录的 `config.json`，不写系统目录、不改 PATH。Linux 版是仓库里的 `linux/` 文件夹，自带脚本、jar、源码和图标，可以整个拷走独立使用。

```bash
cd linux
chmod +x run.sh   # 仅首次
./run.sh
```

`run.sh` **先检测系统里已经安装的 Java，有就直接用，绝不重复下载**（内置运行时 → `JAVA_HOME` → `PATH` → 常见 JVM 目录）。全部找不到才按需下载 Temurin JRE 21（约 45MB）。

> **启动器自身要求 Java 17 或更高**（jar 是 Java 17 字节码）；本地若只有 Java 8/11，脚本会自动跳过并下载 JRE 21。
>
> **游戏本体所需的 Java 由启动器按游戏版本自动单独准备**（老版本精确匹配 Java 8，新版用 17/21），与跑界面的 Java 互不干扰。

Wayland 会话、JBR、强制 X11 等细节见 [HANDOFF.md 第 7 节](HANDOFF.md)。

## 校验与签名（Windows）

两个 exe 体积相同（9,732,224 字节，约 9.3MB），逐字节不同（外壳不同）。下载后可核对哈希：

| 文件 | SHA-256 |
| --- | --- |
| `xyc.Launcher.v1.0.6.exe`（64 位，9,732,224 字节） | `sha256:b0d49c8bb4c67497025cdf051b5844934aff3bdcab0b3bf9b2edd87093e25dc9` |
| `xyc.Launcher.32bit.v1.0.6.exe`（9,732,224 字节） | `sha256:af8c79e7fd029e6bac1a40671a32b31dc901e34e0b4bc99782f6b41ff8781c5d` |
| `xyc.Launcher.Linux.v1.0.6.zip`（10,261,175 字节） | `sha256:c18aec453a56cccf0707eb9ac5a74404c058a5473e0e09ccd367fc1592260ac8` |

> 校验对象为当前 Release（tag `Launcher`）里的 `ProMax` 版本文件；发布新版后请同步更新本表。

对得上就是原版，对不上别运行。

文件属性里是 `xyc Launcher 1.0.5.0`、© `_xycwww_`。

## 核心功能

- **游戏版本下载**：全部版本（release / snapshot / old_beta / old_alpha）；版本 JSON、客户端 jar、全部库（含 native）、资源一次配齐；默认 BMCLAPI 国内镜像、官方→镜像逐文件回退，断点续传 + 重试 + 退避，最终 sha1 校验。
- **Mod 加载器**：Fabric / Quilt / Forge / NeoForge，选好版本自动下库生成启动 profile；Forge / NeoForge 走官方 installer 静默安装。
- **整合包**：搜索 Modrinth（`.mrpack`），自动部署到 `instances/<包名>` 独立实例，按包要求装 MC 版本与加载器。
- **Java 自动检测与下载**：按版本 JSON 的 `javaVersion` 精确配（老版本 Java 8，新版 17/21），本机有就直接用。
- **启动参数**：完整解析 `arguments.jvm` / `arguments.game`，按 os/arch/features 精确启用，自定义分辨率自动传入。
- **文件完整性校验**：按 sha1 逐文件核对，缺失或损坏自动补下。
- **账号**：离线账号；微软正版设备码全链路（refreshToken 自动刷新）；皮肤站 Yggdrasil 登录（LittleSkin / Blessing Skin 等，自动注入 authlib-injector）。
- **设置**：内存 512MB ~ 16GB，下载源 bmclapi / mojang 切换。

详细说明见 [USAGE.md](USAGE.md)。

## 安全提示（摘要）

- 分享启动器文件夹前**先删 `config.json`**（账号与令牌在里面）；整个文件夹也别直接发出去。
- 配置里的 Java 路径会被直接执行，别用别人给的配置。
- P2P 无口令，公共网络别开；证书回落会让企业根证书被信任。详见 [USAGE.md 安全提示](USAGE.md) 与 [SECURITY.md](SECURITY.md)。

## 许可与声明

MIT License，见 [LICENSE](LICENSE)。Copyright (C) 2026 xycwww2025。

可以自由使用、修改、再分发，包括商业用途，也可闭源使用；只需保留版权声明和许可声明。不提供任何担保。

Minecraft 是 Mojang Studios 的商标。本项目为非官方工具，不提供游戏本体，与 Mojang Studios / Microsoft 无关联。
