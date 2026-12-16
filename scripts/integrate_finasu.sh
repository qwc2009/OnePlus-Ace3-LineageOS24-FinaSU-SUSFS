#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK_FILE="${LOCK_FILE:-$ROOT_DIR/locks/sources.json}"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
KERNEL_DIR="${KERNEL_DIR:-$WORK_DIR/kernel}"
FINASU_DIR="${FINASU_DIR:-$WORK_DIR/finasu}"

verify_head() {
    local name="$1" dir="$2" expected actual
    expected="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" "$name.commit")"
    actual="$(git -C "$dir" rev-parse HEAD)"
    [[ "$actual" == "$expected" ]] || { echo "error: $name HEAD $actual != $expected" >&2; exit 1; }
}

verify_head kernel "$KERNEL_DIR"
verify_head finasu "$FINASU_DIR"
[[ -x "$FINASU_DIR/kernel/setup.sh" ]] || { echo "error: FinaSU setup.sh missing" >&2; exit 1; }

(cd "$KERNEL_DIR" && "$FINASU_DIR/kernel/setup.sh" --dir "$FINASU_DIR")

[[ -L "$KERNEL_DIR/drivers/kernelsu" ]] || { echo "error: drivers/kernelsu symlink missing" >&2; exit 1; }
[[ -f "$KERNEL_DIR/drivers/kernelsu/Kconfig" ]] || { echo "error: kernelsu Kconfig not reachable" >&2; exit 1; }
grep -Fq 'obj-$(CONFIG_KSU) += kernelsu/' "$KERNEL_DIR/drivers/Makefile" || { echo "error: drivers/Makefile integration missing" >&2; exit 1; }
grep -Fq 'drivers/kernelsu/Kconfig' "$KERNEL_DIR/drivers/Kconfig" || { echo "error: drivers/Kconfig integration missing" >&2; exit 1; }
echo "[ok] FinaSU v2.0.6 Built-In source integration prepared (not compiled)"
