# HANDOFF（交接文档）

> 给维护者看的：项目架构、构建、CI、发布流程、已知问题。
> 普通用户看 [README.md](README.md) 和 [USAGE.md](USAGE.md)；第三方许可看 [THIRDPARTY.md](THIRDPARTY.md)。

## 1. 项目架构总览

### 一句话

纯 JDK 的 Java/Swing 跨平台启动器：JSON 解析和 HTTP 都是手写的（`core/Json.java`、`core/Http.java`），零第三方 jar、零构建工具依赖。产物 `launcher.jar`，Java 17 字节码，入口 `com.mclauncher.main.Main`。

### 两种发布形态

| 平台 | 形态 | 说明 |
| --- | --- | --- |
| Windows | `.NET 外壳 + 内嵌 jar`（两个 exe：64 / 32 位） | 外壳负责读 jar、找 Java、起进程，外加自动更新、P2P、证书回落等 Windows 专有功能；拆解分析见 [unpacked/README.md](unpacked/README.md) |
| Linux | `linux/` 绿色便携目录 | `run.sh` 自动识别 X11/Wayland、优先复用系统 Java，找不到才下 Temurin JRE 21；目录自包含（脚本 + jar + 图标），可整拷独立使用；源码统一在仓库根 `src/`，`build.sh` 会自动找到 `../src` |

仓库根目录 = Windows 版（`run.bat` / `build.bat` / `unpacked/`，exe 本体在 Releases 下载）；`linux/` = Linux 便携版脚本与运行文件。两套共用仓库根 `src/` 这一份源码（2026-12 起已删除 `linux/src` 重复副本，改源码只改一处，两边同时生效）。

### jar 结构（src/ → launcher.jar）

| 包 | 内容 |
| --- | --- |
| `com/mclauncher/main/` | `Main`：入口。Metal LAF + 全局深色配色 + 全局字体，解析根目录，`Config.load`，显示 `LauncherFrame` |
| `com/mclauncher/ui/` | `LauncherFrame`：主界面（Swing），版本/加载器/整合包/账号/设置各页 |
| `com/mclauncher/core/` | 核心逻辑，见下表 |

### core 模块职责

| 类 | 职责 |
| --- | --- |
| `Config` | `config.json` 读写：gameDir / javaPath / msClientId / downloadMirror / 窗口尺寸 / memoryMb / selectedVersion / javaMajor / accounts |
| `Json` | 手写 JSON 解析与序列化（无 Gson/Jackson） |
| `Http` | 手写 HTTP 下载（进度回调、多源候选、403 退避） |
| `Downloader` | 版本 JSON、客户端 jar、全部库（含 native 解压）、资源；断点续传 + 8 轮重试 + sha1 终检；Forge/NeoForge 继承版本解析 |
| `VersionManager` | 版本列表（release / snapshot / old_beta / old_alpha） |
| `JavaRuntime` | Java 运行时检测与下载：Java 8 统一 Adoptium Temurin；Java 11+ 微软 OpenJDK 官方直链、失败回落 Adoptium；32 位统一 Adoptium |
| `Account` | 离线账号（名字 → 确定性离线 UUID） |
| `MicrosoftAuth` | 微软设备码全链路：OAuth → Xbox Live → XSTS → Minecraft → 玩家档案，refreshToken 自动刷新 |
| `SkinStationAuth` | Yggdrasil API 登录（默认 LittleSkin） |
| `AuthlibInjector` | 按需下载 `authlib-injector.jar`，启动时以 `-javaagent` + `-Dauthlibinjector.side=client` 注入 |
| `ModLoaderManager` | Fabric/Quilt：解析官方 meta 启动 profile（mainClass + JVM 参数 + 库）；Forge/NeoForge：下载官方 installer 静默 `--installClient` 生成继承版本 |
| `ModpackManager` | Modrinth `.mrpack` 搜索 / 版本列表 / 下载解析，部署到 `.minecraft/instances/<包名>` 独立实例 |
| `GameLauncher` | 拼 JVM 参数（`arguments.jvm` 按 os/arch/features 规则）+ classpath + 游戏参数，起游戏进程，回传日志 |

### 只在 Release jar 里、仓库源码没有的类

Release 的 `unpacked/classes/com/mclauncher/core/` 比 `src/` 多这些（只有字节码，源码不在仓库）：`Updater`（自动更新）、`P2PNode`（P2P 局域网分发）、`WinTrust`（证书回落）、`Vault`（令牌加密存储）、`Mirrors`（更新镜像源）、`Log`、`JavaBinary`。所以本地编出来的 jar 比官方包少自动更新和 P2P，见 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 2. 构建方式

**编译全部用云端编译**：日常构建统一走 GitHub Actions 云端流水线（见第 3 节），本地无需搭 JDK 环境；本节命令仅作云端不可用时的应急与调试。

### Windows：build.bat

仓库根目录双击或命令行运行。默认找 `C:\Program Files (x86)\Android\openjdk\jdk-17.0.14\bin`，找不到就用 PATH 里的 `javac`/`jar`。编译 `src/com/mclauncher/{core,ui,main}/*.java` 到 `out/`，打包为 `launcher.jar`（入口 `com.mclauncher.main.Main`），覆盖根目录的 `launcher.jar`。需要 JDK 17+。

### Linux / macOS / Git Bash：linux/build.sh

```bash
cd linux && ./build.sh
# 换 JDK：JAVAC=/path/to/javac JAR=/path/to/jar ./build.sh
# 换目标字节码：RELEASE=21 ./build.sh（默认 17）
```

`--release 17` 固定编到 Java 17 字节码，Java 17/20/21/25 都能跑；源码用了 instanceof 模式匹配，降不到 11，Java 8 跑不了本启动器。

### 无头自测（不用显示器）

```bash
mkdir -p out && javac -encoding UTF-8 -cp launcher.jar -d out HeadlessTest.java
java -cp out:launcher.jar HeadlessTest
```

覆盖：JSON 往返、离线账号 UUID、maven 坐标→路径、Fabric/Quilt 版本列表（联网）、Modrinth 搜索（联网）、config 持久化。

## 3. CI 流程（.github/workflows/）

`.github/workflows/` 下四条云端流水线分工如下（编译全部用云端编译，本地构建仅作应急）：

| workflow | 触发 | 作用 |
| --- | --- | --- |
| `build.yml` | push（`main` / `linux`）、任意 PR、手动 | 编译 `src` → `launcher.jar` + 无头冒烟测试，上传 artifact |
| `code-review.yml` | push（`main` / `linux`）、任意 PR、手动 | 代码审核：JDK 17 / 21 矩阵编译 `src/` + 冲突标记 / 行尾空白 / UTF-8 代码卫生检查 |
| `docs-review.yml` | push / PR 改动 md、每周一巡检、手动 | 文档审核：markdownlint（配置 `.markdownlint.jsonc`）+ lychee 链接检查（链接失败只报告不阻塞） |
| `release.yml` | 推送 `v*` tag、手动 | 发行版编译：构建 `launcher.jar` + 冒烟测试；打 `v*` tag 自动发 GitHub Release 并附 jar 与 SHA-256 |

### build.yml 细节

- **触发**：push 到 `main` / `linux` 分支、任意 PR、手动 `workflow_dispatch`
- **Runner**：ubuntu-latest，单个 `build` job
- **步骤**：
  1. checkout
  2. setup-java：Temurin JDK 17
  3. 编译：`javac --release 17 -encoding UTF-8 -d out $(find src -name '*.java')` + `jar cfe launcher.jar com.mclauncher.main.Main`
  4. 无头冒烟测试（`continue-on-error: true`，**失败不挡构建**）：编译并运行 `HeadlessTest.java`（内容同上）
  5. 上传 artifact `xyc-launcher`（launcher.jar）

## 4. 发布流程

### 当前 Release 布局

- 正式 tag **`Launcher`**：挂 v1.0.6ProMax 三文件——`xyc.Launcher.v1.0.6.exe`（64 位）、`xyc.Launcher.32bit.v1.0.6.exe`、`xyc.Launcher.Linux.v1.0.6.zip`（linux/ 目录的 zip）
- 预发布 tag（示例）：**`v1.0.7-ci`**：挂 CI 构建的 `launcher.jar`（从 build workflow 的 artifact 取）

### 发新版步骤

1. Windows 侧编好外壳 exe（.NET 工程不在本仓库），zip 好 linux/ 目录
2. 建 Release：正式版用 tag `Launcher`（或直接新建 tag），预发布用 `v1.0.x-ci` 类 tag 并勾选 pre-release
3. 用 GitHub API 上传 asset（未认证每 IP 每小时 60 次请求，慢网/重试时注意）：

   ```bash
   # 1) 拿该 tag 对应 Release 的 id
   curl -s -H "Authorization: Bearer $TOK" \
     https://api.github.com/repos/xyc-launcher/Launcher/releases/tags/Launcher

   # 2) 上传每个 asset（Content-Type 要按文件类型填）
   curl -s -L -H "Authorization: Bearer $TOK" \
     -H "Content-Type: application/octet-stream" \
     --data-binary @xyc.Launcher.v1.0.6.exe \
     "https://api.github.com/repos/xyc-launcher/Launcher/releases/{id}/assets?name=xyc.Launcher.v1.0.6.exe&label=v1.0.6ProMax"
   ```

4. **同步 sha 表**：对三个 asset 实算 SHA-256（`sha256sum` / PowerShell `Get-FileHash`），更新 [README.md](README.md)「校验与签名」一节的表和文件大小描述——三个值必须和线上一致，见「已知问题」
5. 需要的话更新徽章里的版本号（`version-1.0.6ProMax`）

## 5. 已知问题

- **校验表与版本强耦合**：README 的 sha256 表、文件名、字节数都绑死当前 Release（tag `Launcher`）。发新版忘改表，用户拿旧表校验新文件会全对不上；反过来新文件被拿旧表验也会误判。发版清单里必须有「重算 sha 并改 README」这一步。
- **src/ 缺 P2P 与自动更新源码**：本地编译产物比官方 Release 包少这两块（还有 WinTrust/Vault/Mirrors/Log/JavaBinary），不是 bug，交接时别当缺陷修。
- **unpacked/ 是 1.0.1 的拆解**：内嵌 jar 145,672 字节 / 49 个 class；v1.0.6 内嵌 jar 是 125,473 字节 / 44 个 class。两者 class 数对不上是正常的，引用拆解数据时注明版本。
- **P2P 偏脆**：有设备连着不发请求会拖慢局域网互传；无口令，公共网络禁止开启（见 [SECURITY.md](SECURITY.md) 和 [USAGE.md](USAGE.md) 安全提示）。
- **JBR 的 WLToolkit 是实验性的**：原生窗口装饰、拖放、部分输入法不完善；对本启动器的 Swing 界面无影响，出问题用 `XYC_UI=x11` 回退。
- **Java 运行库和皮肤站插件（authlib-injector）下载没有哈希校验**，只靠 HTTPS 保来源；版本/客户端/库/资源有 sha1/sha256 校验。
- **Forge / NeoForge 安装靠官方 installer**，国内网络偶尔超时，重试通常就好。
- **整合包只认 `.mrpack`**；加载器版本列表走镜像，镜像没同步时会缺。

## 6. 发布包拆解（自旧 README 移入）

Release 里的 exe 是「.NET 外壳 + 内嵌 jar」两层，拆出来的东西都在 [`unpacked/`](unpacked/README.md)：

- `xyc_embedded.jar`：从 exe 原样取出的 jar，125,473 字节，44 个 class（v1.0.6；1.0.1 时代是 145,672 字节 / 49 个 class）
- `classes/`：同一个 jar 展开后的内容，可直接反编译
- `shell/pe-info.txt`：PE 结构、版本资源、外壳方法名和字符串常量
- `shell/xyc.Launcher.cer`：签名证书（DER）
- `extract.py`：复现脚本，拿原版 exe 自己跑一遍就能得到上面这些

两个 exe（64 / 32 位）里的 jar 逐字节相同，只有外壳不一样。PE 结构的完整分析（节区大小表、版本资源、签名链、外壳方法名清单）在 [unpacked/README.md](unpacked/README.md)。

## 7. Linux 图形模式细节（X11 / Wayland，自旧 README 移入）

`run.sh` 会**自动识别当前图形会话，并优先复用本地已有 Java，不会为了 Wayland 而强制下载**：

| 会话 | 本地 Java 情况 | 行为 |
| --- | --- | --- |
| Wayland | 本地 Java 就是 JBR（含 `libawt_wlawt.so`） | 直接复用，**原生 Wayland**，不下载 |
| Wayland | 本地是普通 Java（OpenJDK/Temurin…） | 直接用它走 **XWayland**，**不下载** |
| Wayland | 完全没有 Java | 才自动下载 JBR21 走原生 |
| X11 | 有本地 Java | 直接用它走原生 X11，不下载 |

也就是说：**默认不会因为 Wayland 就下载 95MB 的 JBR**。终端会明确告诉你用的是本地 Java 还是原生 Wayland；如果本地 Java 不是 JBR，会提示「本地 Java 不含 WLToolkit，在 Wayland 下通过 XWayland 运行」。

**想要原生 Wayland** 时有两种方式，按需选择：

```bash
# 方式 A：想原生，但允许自动下载 JBR（仅在本地 Java 不支持时下载一次到 .jbr/）
XYC_FORCE_NATIVE_WAYLAND=1 ./run.sh

# 方式 B：自己已有 JBR，直接指定（完全不下载）
JBR_HOME=/path/to/jbr ./run.sh
# 或把 JBR 解压到启动器目录的 .jbr/ 文件夹，脚本自动识别
```

### 强制图形模式

| 命令 | 效果 |
| --- | --- |
| `./run.sh` | 自动：优先用本地 Java；本地是 JBR 才走原生 Wayland，否则 X11/XWayland，**均不下载** |
| `XYC_FORCE_NATIVE_WAYLAND=1 ./run.sh` | Wayland 下强制原生：本地 Java 不支持时自动下载 JBR |
| `XYC_UI=wayland ./run.sh` | 强制原生 Wayland（没有 JBR 会自动下载） |
| `XYC_UI=x11 ./run.sh` | 强制 X11 / XWayland（用本地 Java） |
| `XYC_VULKAN=1 XYC_UI=wayland ./run.sh` | 原生 Wayland + Vulkan 硬件渲染（需显卡驱动支持） |

### 为什么需要 JBR

原生 Wayland 工具包（`WLToolkit`）目前**只在 JetBrains Runtime 里提供**，标准 OpenJDK / Temurin / 微软 OpenJDK 都没有。普通 Java 在 Wayland 下只能走 XWayland 兼容层（高分屏模糊、窗口集成差）。JBR 由 JetBrains 发布、基于 OpenJDK 21、可自由使用，下载源是 `cache-redirector.jetbrains.com`（`XYC_JBR_URL` / `XYC_JBR_VERSION` 可覆盖）。

> 已知限制（JBR 的 WLToolkit 实验性部分）：原生窗口标题栏/decoration、拖放、部分输入法尚不完善；对本启动器的标准 Swing 界面无影响。若遇到兼容问题，`XYC_UI=x11 ./run.sh` 即可走 XWayland 回退。

### 诊断与桌面集成

```bash
# Wayland 原生支持诊断
chmod +x wayland-check.sh
./wayland-check.sh

# 注册到应用菜单 / 桌面（可选）
./install-desktop.sh
```

图形界面直接双击：在文件管理器里右键 `run.sh` → 属性 → 权限 → 勾选「允许作为程序执行」，之后双击即可；或在「打开方式」里选终端运行。

## 8. Linux 目录结构与编译（自旧 README 移入）

`linux/` 是自包含的一整份，拷到任意位置都能跑（源码在仓库根 `src/`，不再随目录重复携带）：

```text
linux/
├── run.sh                 主启动脚本（自动识别 X11/Wayland，自动找/下 Java）
├── wayland-check.sh       Wayland 原生支持诊断
├── build.sh               从源码重新编译 launcher.jar（自动找 ../src）
├── install-desktop.sh     注册到应用菜单/桌面
├── xyc-launcher.desktop   桌面项模板
├── launcher.jar           启动器本体（跨平台）
├── assets/icon.png        图标（desktop 项引用）
├── config.json            首次运行后自动生成（含账号，勿外发）
├── .jbr/                  Wayland 原生运行时（首次在 Wayland 下运行自动下载）
└── .minecraft/            游戏目录（版本/库/资源/运行时/整合包实例）
```

从源码重新编译需要 JDK（含 `javac`，如 `sudo apt install openjdk-21-jdk`）和完整仓库（仓库根 `src/`），用法见上文「构建方式」；只拷走 `linux/` 目录的场景直接用自带 `launcher.jar` 或到 Releases 下载。
