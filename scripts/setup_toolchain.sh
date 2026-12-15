#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
COMMIT="${CLANG_COMMIT:-95dda9288fa9274374c937c2017054f19bcdb9e6}"
DEST="${CLANG_DIR:-$WORK_DIR/toolchain/clang-r450784e}"
URL="https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/${COMMIT}/clang-r450784e.tar.gz"
if [[ -x "$DEST/bin/clang" ]] && "$DEST/bin/clang" --version | grep -Fq '14.0.7'; then
    echo "[ok] cached clang-r450784e"
    exit 0
fi
mkdir -p "$DEST"
tmp="${DEST}.tar.gz"
curl --fail --location --retry 3 --output "$tmp" "$URL"
tar -xzf "$tmp" -C "$DEST"
rm -f "$tmp"
"$DEST/bin/clang" --version | grep -Fq '14.0.7' || { echo "error: unexpected clang version" >&2; exit 1; }
echo "[ok] installed pinned clang-r450784e"
