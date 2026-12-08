#!/usr/bin/env bash
# 发版打包：一次生成推送树、文档树和两个 Release 附件。
#
# 用法（在仓库根目录，即 main 上）：
#   bash tools/pack.sh 1.13.20 ../KeiUpdate . out
#     1  版本号
#     2  gupdate 源码目录（含 src/ res/ test/ AndroidManifest.xml）
#     3  文档目录（本仓库 checkout，含 README.md docs/）
#     4  输出目录
#
# 产物：push-<v>.zip  docs-<v>.zip  G-Update-<v>-src.zip  changes-<v>.zip
set -euo pipefail

VERSION="${1:-}"
GUPDATE="${2:-}"
DOCS="${3:-}"
OUT="${4:-out}"

if [ -z "$VERSION" ] || [ -z "$GUPDATE" ] || [ -z "$DOCS" ]; then
    echo "用法: bash tools/pack.sh <version> <gupdate目录> <文档目录> [输出目录]" >&2
    exit 2
fi
for need in "$GUPDATE/AndroidManifest.xml" "$DOCS/README.md"; do
    if [ ! -e "$need" ]; then
        echo "缺少 $need" >&2
        exit 1
    fi
done

mkdir -p "$OUT"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
OUT_ABS="$(cd "$OUT" && pwd)"

# --- 1. 推 gupdate 分支的树：整个源码目录，tools/ 也带上，CI 要跑扫描脚本 ---
mkdir -p "$STAGE/push/gupdate"
for part in src res test tools AndroidManifest.xml build.sh; do
    [ -e "$GUPDATE/$part" ] && cp -r "$GUPDATE/$part" "$STAGE/push/gupdate/"
done
rm -rf "$STAGE/push/gupdate/build"
(
    cd "$STAGE/push"
    rm -f "$OUT_ABS/push-$VERSION.zip"
    zip -qr "$OUT_ABS/push-$VERSION.zip" gupdate
)

# --- 2. 推 main 的文档树 ---
mkdir -p "$STAGE/docs"
for part in README.md root-README.md RELEASE.md LICENSE NOTICE docs tools; do
    [ -e "$DOCS/$part" ] && cp -r "$DOCS/$part" "$STAGE/docs/"
done
WF="$(dirname "$DOCS")/wf"
if [ -d "$WF" ]; then
    mkdir -p "$STAGE/docs/.github/workflows"
    cp "$WF"/*.yml "$STAGE/docs/.github/workflows/"
fi
(
    cd "$STAGE/docs"
    rm -f "$OUT_ABS/docs-$VERSION.zip"
    zip -qr "$OUT_ABS/docs-$VERSION.zip" .
)

# --- 3. Release 附件：源码包 ---
(
    cd "$STAGE/push/gupdate"
    rm -f "$OUT_ABS/G-Update-$VERSION-src.zip"
    zip -qr "$OUT_ABS/G-Update-$VERSION-src.zip" .
)

# --- 4. Release 附件：变更包（文档 + 可选的 CHANGES.md） ---
if [ -e "$DOCS/CHANGES.md" ]; then
    cp "$DOCS/CHANGES.md" "$STAGE/docs/"
fi
(
    cd "$STAGE/docs"
    rm -f "$OUT_ABS/changes-$VERSION.zip"
    zip -qr "$OUT_ABS/changes-$VERSION.zip" .
)

echo "已生成："
ls -lh "$OUT_ABS"/push-"$VERSION".zip "$OUT_ABS"/docs-"$VERSION".zip \
       "$OUT_ABS"/G-Update-"$VERSION"-src.zip "$OUT_ABS"/changes-"$VERSION".zip | awk '{print "  " $9 "  " $5}'