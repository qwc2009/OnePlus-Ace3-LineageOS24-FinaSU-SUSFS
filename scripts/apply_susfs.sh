#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK_FILE="${LOCK_FILE:-$ROOT_DIR/locks/sources.json}"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
KERNEL_DIR="${KERNEL_DIR:-$WORK_DIR/kernel}"
FINASU_DIR="${FINASU_DIR:-$WORK_DIR/finasu}"
PATCH="${PATCH:-$ROOT_DIR/patches/susfs/50_add_susfs_android13-5.15_astonc.patch}"

[[ -L "$KERNEL_DIR/drivers/kernelsu" ]] || { echo "error: run scripts/integrate_finasu.sh first" >&2; exit 1; }
[[ -x "$FINASU_DIR/kernel/tools/check_susfs_inline.sh" ]] || { echo "error: FinaSU inline checker missing" >&2; exit 1; }

expected_sum="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" susfs.candidate_patch_sha256)"
actual_sum="$(sha256sum "$PATCH" | awk '{print $1}')"
[[ "$actual_sum" == "$expected_sum" ]] || { echo "error: SUSFS candidate patch SHA-256 mismatch" >&2; exit 1; }

if git -C "$KERNEL_DIR" apply --reverse --check "$PATCH" >/dev/null 2>&1; then
    echo "[ok] SUSFS candidate already applied"
else
    git -C "$KERNEL_DIR" apply --check --whitespace=nowarn "$PATCH"
    git -C "$KERNEL_DIR" apply --whitespace=nowarn "$PATCH"
    echo "[ok] SUSFS candidate applied"
fi

"$FINASU_DIR/kernel/tools/check_susfs_inline.sh" "$KERNEL_DIR"
