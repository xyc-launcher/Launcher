# 使用说明

[README.md](README.md) 讲了怎么装、怎么校验；这篇讲**用**：配置字段、离线账号、加载器选择这些界面里的细节。安全相关必读「安全提示」。

## 界面结构

主窗口一个页面几块：原版游戏（版本选择 + 启动）、加载器（Fabric/Quilt/Forge/NeoForge）、整合包（Modrinth 搜索）、账号、设置。界面下方是日志区，出问题的第一现场，报 bug 时把这里贴出来（见 [CONTRIBUTING.md](CONTRIBUTING.md)）。

## config.json 字段

启动器同目录的 `config.json`，首次运行自动生成，改完保存或退出时会写回。

| 字段 | 默认 | 说明 |
| --- | --- | --- |
| `gameDir` | `<启动器目录>/.minecraft` | 游戏目录，可改成绝对路径；整合包实例在它下面的 `instances/<包名>` |
| `javaPath` | `""` | 跑界面的 Java 路径。留空 = 自动找；**Windows 只校验文件名是 `java.exe` 和 `-version` 输出**，别用别人给的值 |
| `msClientId` | `0add8caf-2cc6-4546-b798-c3d171217dd9` | 微软登录用的共享 Azure AD 客户端 ID，一般不用动 |
| `downloadMirror` | `bmclapi` | `bmclapi`（国内镜像）或 `mojang`（官方）。加载器/整合包之外的游戏文件都走这个源 |
| `windowWidth` / `windowHeight` | `960` / `640` | 窗口尺寸 |
| `memoryMb` | `2048` | 游戏堆内存，界面里 512MB ~ 16GB 可调 |
| `selectedVersion` | `""` | 上次选的 MC 版本 id，空 = 没选 |
| `javaMajor` | `-1` | `-1` 按游戏版本要求（推荐）；`0` 用本机最新版；`>0` 固定大版本（如 `17`，仅兼容时生效） |
| `accounts` | `[]` | 账号列表（离线 / 微软 / 皮肤站），**含令牌，整个文件别外发** |
| `selectedAccount` | `-1` | 当前选中的账号下标 |

只想换游戏目录：改 `gameDir`，或者干脆在同目录放个 `.minecraft` 文件夹（默认就找它）。

## 离线账号

账号页选「离线」，输任意名字即可。启动器按名字生成**确定性离线 UUID**（同名永远同 UUID），能跑单机、局域网、部分第三方服务器（官方服务器和要正版校验的服务器进不去）。

- 微软正版：设备码登录，会弹一次性码让你在浏览器输，比网页回调多一步；自动存 `refreshToken`，过期自动刷新。账号没买 Java 版会提示「未获取到 Minecraft 资料」，先离线。
- 皮肤站外置：填 Yggdrasil API 地址（默认 LittleSkin）+ 账号密码。启动时自动下载 `authlib-injector.jar` 并以 `-javaagent` 注入，支持 LittleSkin、Blessing Skin 等兼容站点。

## 加载器选择

加载器页先选 MC 版本（Forge/NeoForge 必须有），再选加载器和版本：

- **Fabric / Quilt**：解析官方 meta 的启动 profile，选完直接下库启动，不需要装。
- **Forge / NeoForge**：启动时自动下载官方 installer 静默安装（`--installClient`），生成继承版本；国内网络偶尔超时，重试就好。
- 版本列表缺版本：走的是镜像，镜像没同步，换下载源（设置页）或稍后刷新。

## 整合包

整合包页搜 Modrinth（`.mrpack`），选版本下载。会解析 `modrinth.index.json`，把 mods 和覆盖文件部署到 `gameDir/instances/<包名>` 独立实例，按整合包要求自动装对应 MC 版本和加载器，不污染默认 `.minecraft`。

只认 `.mrpack`；CurseForge 的 zip 要先转换。

## Java 怎么选

「Java」下拉（设置页）：

| 选项 | 行为 |
| --- | --- |
| 自动：按游戏版本要求（默认，推荐） | 读版本 JSON 的 `javaVersion`：老版本（1.12 及以前）精确配 Java 8，新版配 17/21 |
| 自动：使用最新版 | 用本机检测到的最新 Java |
| 固定 Java 17 / 固定 Java 21 | 写死，仅当游戏兼容时生效 |

自动检测顺序（找不到才下载）：内置运行时 `.minecraft/runtime/` → `JAVA_HOME` → 常见安装目录（`/usr/lib/jvm`、Eclipse Adoptium、Microsoft、Zulu、Corretto、sdkman 等）→ `PATH`。下载源：Java 8 统一 Adoptium Temurin；Java 11+ 先微软 OpenJDK 官方直链、失败回落 Adoptium；32 位统一 Adoptium。

**启动器自身**要 Java 17+（jar 是 17 字节码）；**游戏要用的 Java** 是启动器按游戏版本单独准备的，两边互不干扰——用 Java 21 跑界面照样能启动需要 Java 8 的老游戏。游戏崩溃日志提到 Java 版本时，多半是手动指定过不兼容的 `javaPath`，改回「自动」。

## 校验文件完整性

「校验文件完整性」按钮：按版本 JSON 的 sha1 逐文件核对当前版本的客户端 jar、全部库与资源，缺失或损坏自动补下，完成时返回修复数量。下了一半断网、或者别人动过游戏目录，点它就行。

## 下载与网络

- 下载默认 BMCLAPI 国内镜像，官方源 → 镜像逐文件回退；断点续传 + 8 轮重试 + 403 指数退避；最终按 sha1 校验，不符自动重下。
- Forge/NeoForge/Fabric 的 maven 在镜像模式下走 BMCLAPI 的 `/maven/` 代理。
- 首次启动要下 Java 的话是几十 MB，网速慢会停在下载阶段，等它跑完。
- Windows 自动更新查 GitHub API，同 IP 每小时 60 次上限，限流就过会儿再点；「检查更新」第一次要手动填一次 `xyc-launcher/Launcher`，填一次就记进 `config.json`。

## 安全提示（必读）

### 分享文件夹前

删掉 `config.json`——那是你的账号文件。登录令牌在新版里加密存放、密钥单独一个文件，所以**整个启动器文件夹都别直接发出去**。别接收别人发来的 `config.json`，也不要拿别人的配置覆盖自己的，用启动器自己生成的那份。

### 配置与执行

配置里的 Java 路径会被直接执行（Windows 只校验文件名是不是 `java.exe` 和 `-version` 输出）。别用别人给的配置。

### 下载源

版本和加载器尽量从官方或 BMCLAPI 下，别为了快随手切到不认识的镜像。`mcimirror.com` 这类第三方镜像提供的是版本清单，选它就意味着装哪个客户端由它决定。Java 运行库和皮肤站插件下载时没做哈希校验，只靠 HTTPS 保证来源可信。

### P2P 局域网分发（仅 Windows Release 版）

P2P 没有口令。同一局域网里连上端口（默认 48901，UDP 广播发现，30 秒无心跳判离线）就能取走游戏目录里的文件（日志、存档、别的启动器留下的账号库等，前提是猜对路径），还会广播这台机器的电脑名。谁已经下过某个文件，别人直接从那台拉，不走公网；同一文件最多 5 台并发，落盘前按 sha1 核对、原子替换。

**公共 Wi-Fi、网吧、公司网络里别开着**：那等于把游戏目录挂在局域网里给人看。不需要就改 `p2pEnabled` 为 `false`（在 Windows 外壳的 config 里；Linux 开源版没有这功能）。首次启动会被 Windows 防火墙拦一下，选「专用网络」允许。有人连着不发请求会拖慢互传，这是已知短板。

### 证书回落（仅 Windows Release 版）

1.0.1 起 HTTPS 在 Java 自带证书校验失败时回落到 Windows 根证书库。装过企业代理 / 抓包工具根证书的机器，那些连接也会被当成可信，介意就自己留意。

## 常见问题

- **Linux 双击 run.sh 没反应**：文件管理器先允许「作为程序执行」，或终端里 `./run.sh`。
- **提示下载 Java 失败**：系统没检测到 Java 且网络不通。手动装 Java 17+ 后设 `JAVA_HOME`，或把任意 JDK 解压到 `.minecraft/runtime/` 下，脚本优先用本地的。
- **Wayland 下没走原生、提示走 XWayland**：本地 Java 不是 JBR，这是默认行为（不下载）；要原生见 [HANDOFF.md](HANDOFF.md) 第 7 节。
- **Wayland 下窗口样式怪 / 输入法异常**：JBR WLToolkit 实验性限制，`XYC_UI=x11 ./run.sh` 回退 XWayland。
- **中文显示成方块（Linux）**：缺中文字体，装 `fonts-noto-cjk`（Debian/Ubuntu）或 `wqy-microhei` 后重启启动器。
- **提示「未获取到 Minecraft 资料」**：这个微软账号没买 Java 版，先用离线模式。
- **整合包只认 `.mrpack`**：CurseForge 的 zip 格式需要先转换。
- **想换游戏目录**：改 `config.json` 的 `gameDir`，或同目录建 `.minecraft`（默认就是它）。
