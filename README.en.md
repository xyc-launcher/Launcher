# xyc Launcher

[中文](README.md) | **English**

![Build](https://github.com/xyc-launcher/Launcher/actions/workflows/build.yml/badge.svg)
![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)
![Version](https://img.shields.io/badge/version-1.0.6ProMax-green.svg)

A minimal, portable Minecraft Java Edition launcher. **Works on Windows and Linux.** The core is a cross-platform Java/Swing program that sets up the right Java runtime automatically for each game version.

Minecraft: Java Edition only.

## Documentation

| Doc | Contents |
| --- | --- |
| [USAGE.md](USAGE.md) | User guide: config.json fields, offline accounts, mod loaders, Java selection, security notes, FAQ |
| [HANDOFF.md](HANDOFF.md) | Maintainer handoff: architecture, builds, CI, release process, known issues, exe teardown, Wayland details |
| [THIRDPARTY.md](THIRDPARTY.md) | Third-party components and licenses (this repo has zero third-party libraries) |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Reporting bugs / sending PRs |
| [SECURITY.md](SECURITY.md) | Security policy and vulnerability reporting |

> The docs are currently written in Chinese; this README is the English summary.

## Download & Run

### Windows

| Build | Size | File |
| --- | --- | --- |
| 64-bit (recommended) | 9 MB | `xyc.Launcher.v1.0.6.exe` |
| 32-bit | 9 MB | `xyc.Launcher.32bit.v1.0.6.exe` |

- System: Windows + .NET Framework 4.x (built into Win10/Win11, nothing to install)
- Java: not needed manually. It is looked up in `JAVA_HOME`, the registry, `.minecraft\runtime`, then `PATH`; if none is found it is downloaded automatically
- Config: double-click to run; settings live in `config.json` next to the exe
- Release builds also include auto-update, P2P LAN sharing, and certificate fallback (Windows only) — see [USAGE.md](USAGE.md)

### Linux

Portable by design: put the folder anywhere and run it. Settings go to `config.json` in the same folder; nothing is written to system directories and PATH is untouched. The Linux edition is the `linux/` folder in this repo — scripts, jar, sources and icon, fully self-contained.

```bash
cd linux
chmod +x run.sh   # first time only
./run.sh
```

`run.sh` **reuses any Java already installed on the system — it never downloads one just in case** (built-in runtime → `JAVA_HOME` → `PATH` → common JVM dirs). Only when none is found does it download a Temurin JRE 21 (~45 MB).

> **The launcher itself needs Java 17+** (the jar is Java 17 bytecode); if you only have Java 8/11 locally, the script skips it and downloads JRE 21.
>
> **The game's Java is provisioned separately by the launcher per game version** (exact Java 8 for old versions, 17/21 for new ones), independent of the Java running the UI.

Wayland sessions, JBR, forcing X11, etc.: see [HANDOFF.md §7](HANDOFF.md).

## Verification & Signatures (Windows)

Both exes are the same size (9,732,224 bytes, ~9.3 MB) but byte-different (different shells). Verify the hash after download:

| File | SHA-256 |
| --- | --- |
| `xyc.Launcher.v1.0.6.exe` (64-bit, 9,732,224 bytes) | `sha256:b0d49c8bb4c67497025cdf051b5844934aff3bdcab0b3bf9b2edd87093e25dc9` |
| `xyc.Launcher.32bit.v1.0.6.exe` (9,732,224 bytes) | `sha256:af8c79e7fd029e6bac1a40671a32b31dc901e34e0b4bc99782f6b41ff8781c5d` |
| `xyc.Launcher.Linux.v1.0.6.zip` (10,261,175 bytes) | `sha256:c18aec453a56cccf0707eb9ac5a74404c058a5473e0e09ccd367fc1592260ac8` |

> The files being verified are the `ProMax` versions in the current Release (tag `Launcher`); update this table when a new release ships.

Matches → genuine. Doesn't match → don't run it.

File properties show `xyc Launcher 1.0.5.0`, © `_xycwww_`.

## Core Features

- **Game version downloads**: all channels (release / snapshot / old_beta / old_alpha); version JSON, client jar, all libraries (incl. natives) and assets set up in one go; BMCLAPI CN mirror by default with per-file fallback to official sources, resume + retries + backoff, final sha1 verification.
- **Mod loaders**: Fabric / Quilt / Forge / NeoForge; picking a version auto-downloads the loader libraries and generates a launch profile; Forge / NeoForge install silently via the official installer.
- **Modpacks**: search Modrinth (`.mrpack`), auto-deploy into an isolated `instances/<pack>` instance, install the required MC version and loader automatically.
- **Java auto-detection & download**: matches the version JSON's `javaVersion` exactly (Java 8 for old versions, 17/21 for new ones); reuses whatever is on the machine when possible.
- **Launch arguments**: full parsing of `arguments.jvm` / `arguments.game`, enabled precisely by os/arch/features, custom resolution passed through automatically.
- **Integrity check**: per-file sha1 verification of client jar, libraries and assets; missing or corrupted files are re-downloaded automatically.
- **Accounts**: offline accounts; Microsoft device-code full chain (refreshToken auto-refresh); skin-station Yggdrasil login (LittleSkin / Blessing Skin, etc., with authlib-injector auto-injected).
- **Settings**: 512 MB – 16 GB RAM, download source switch between bmclapi and mojang.

Details in [USAGE.md](USAGE.md).

## Security Notes (TL;DR)

- **Delete `config.json` before sharing the launcher folder** (it holds your accounts and tokens); don't hand out the whole folder as-is either.
- The Java path in the config gets executed directly — never use someone else's config.
- P2P has no password; keep it off on public networks. Certificate fallback trusts enterprise root CAs. See [USAGE.md security section](USAGE.md) and [SECURITY.md](SECURITY.md).

## License

MIT License, see [LICENSE](LICENSE). Copyright (C) 2026 xycwww2025.

Free to use, modify and redistribute, including commercially and closed-source; keep the copyright and license notices. No warranty of any kind.

Minecraft is a trademark of Mojang Studios. This project is an unofficial tool, does not provide the game itself, and is not affiliated with Mojang Studios / Microsoft.
