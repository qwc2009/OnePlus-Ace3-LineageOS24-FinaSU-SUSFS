#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK_FILE="${LOCK_FILE:-$ROOT_DIR/locks/sources.json}"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
for name in kernel device common_device devicetrees modules finasu susfs anykernel3; do
    expected="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" "$name.commit")"
    actual="$(git -C "$WORK_DIR/$name" rev-parse HEAD)"
    [[ "$actual" == "$expected" ]] || { echo "error: $name $actual != $expected" >&2; exit 1; }
    echo "[ok] $name $actual"
done
expected_sum="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" susfs.candidate_patch_sha256)"
actual_sum="$(sha256sum "$ROOT_DIR/patches/susfs/50_add_susfs_android13-5.15_astonc.patch" | awk '{print $1}')"
[[ "$actual_sum" == "$expected_sum" ]] || { echo "error: patch sha256 mismatch" >&2; exit 1; }
echo "[ok] SUSFS candidate patch $actual_sum"
