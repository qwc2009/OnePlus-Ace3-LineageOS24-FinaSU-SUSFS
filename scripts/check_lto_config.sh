#!/usr/bin/env bash
set -euo pipefail
CONFIG_FILE="${1:?usage: $0 <kernel .config>}"
[[ -f "$CONFIG_FILE" ]] || { echo "error: config file not found: $CONFIG_FILE" >&2; exit 1; }
is_enabled() { grep -qx "CONFIG_$1=y" "$CONFIG_FILE"; }
is_disabled() { grep -qx "# CONFIG_$1 is not set" "$CONFIG_FILE"; }

if ! is_enabled LTO_CLANG_THIN; then
    echo "error: ThinLTO is not enabled after olddefconfig (CONFIG_LTO_CLANG_THIN=y missing)" >&2
    exit 1
fi
if ! is_enabled LTO_CLANG; then
    echo "error: CONFIG_LTO_CLANG=y is missing after olddefconfig" >&2
    exit 1
fi
if ! is_disabled LTO_CLANG_FULL; then
    echo "error: Full LTO is still enabled or LTO full state is invalid" >&2
    exit 1
fi
if ! is_disabled LTO_NONE; then
    echo "error: CONFIG_LTO_NONE is enabled or LTO choice state is invalid" >&2
    exit 1
fi
echo "[ok] ThinLTO active: CONFIG_LTO_CLANG_THIN=y; Full LTO and LTO_NONE disabled"
