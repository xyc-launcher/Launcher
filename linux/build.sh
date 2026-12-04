#!/usr/bin/env bash
# 从源码重新编译 launcher.jar（跨平台：Linux / macOS / Windows Git Bash）
set -eu
cd -- "$(dirname -- "$0")" || exit 1
ROOT="$(pwd -P)"

JAVAC="${JAVAC:-javac}"
JAR="${JAR:-jar}"
if ! command -v "$JAVAC" >/dev/null 2>&1; then
    echo "错误：找不到 javac，请安装 JDK（如 sudo apt install openjdk-21-jdk）或设置 JAVAC 环境变量。" >&2
    exit 1
fi

OUT="$ROOT/out"
rm -rf "$OUT"
mkdir -p "$OUT"

# 源码统一放在仓库根 src/（linux/ 内不再重复一份，2026-12 起合并维护）。
# 兼容旧版便携目录：若 linux/ 旁边仍带 src/ 则继续使用旧位置。
SRC_DIR="$ROOT/src"
if [ ! -d "$SRC_DIR" ] && [ -d "$ROOT/../src" ]; then
    SRC_DIR="$(cd -- "$ROOT/.." && pwd -P)/src"
fi
if [ ! -d "$SRC_DIR" ]; then
    echo "错误：找不到源码目录 src/（在 $ROOT 或 $ROOT/.. 均未找到）。" >&2
    echo "完整源码在 GitHub 仓库根目录；便携拷贝请直接使用本目录的 launcher.jar 或到 Releases 下载。" >&2
    exit 1
fi

# 固定编译到 Java 17 字节码：Java 17/20/21/25 都能运行，兼容性最好
# （源码用了 instanceof 模式匹配，无法降到 11；老 Java 8 跑不了本启动器）
RELEASE="${RELEASE:-17}"
echo "正在编译源码（--release $RELEASE）：$SRC_DIR …"
"$JAVAC" --release "$RELEASE" -encoding UTF-8 -d "$OUT" $(find "$SRC_DIR" -name '*.java')

echo "正在打包 launcher.jar…"
rm -f "$ROOT/launcher.jar"
"$JAR" cfe "$ROOT/launcher.jar" com.mclauncher.main.Main -C "$OUT" .

echo "完成：$ROOT/launcher.jar"
