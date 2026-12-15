#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK_FILE="${LOCK_FILE:-$ROOT_DIR/locks/sources.json}"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"

lock_get() {
    python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" "$1"
}

fetch_one() {
    local name="$1" repo="$2" commit="$3" dest="$WORK_DIR/$name"
    if [[ -d "$dest/.git" ]]; then
        local have
        have="$(git -C "$dest" rev-parse HEAD)"
        if [[ "$have" != "$commit" ]]; then
            echo "error: $name HEAD mismatch: have $have want $commit" >&2
            return 1
        fi
        echo "[ok] $name $have"
        return 0
    fi
    if [[ -e "$dest" ]]; then
        echo "error: $dest exists but is not a git checkout" >&2
        return 1
    fi
    mkdir -p "$WORK_DIR"
    git init -q "$dest"
    git -C "$dest" remote add origin "$repo"
    git -C "$dest" fetch --depth=1 origin "$commit"
    git -C "$dest" checkout -q --detach FETCH_HEAD
    local have
    have="$(git -C "$dest" rev-parse HEAD)"
    if [[ "$have" != "$commit" ]]; then
        echo "error: fetched $name at $have, want $commit" >&2
        return 1
    fi
    echo "[ok] cloned $name $have"
}

command -v git >/dev/null
command -v python3 >/dev/null
for name in kernel device common_device devicetrees modules finasu susfs anykernel3; do
    repo="$(lock_get "$name.repository")"
    commit="$(lock_get "$name.commit")"
    fetch_one "$name" "$repo" "$commit"
done
ln -sfn devicetrees "$WORK_DIR/sm8550-devicetrees"
ln -sfn modules "$WORK_DIR/sm8550-modules"
echo "[ok] compatibility source links prepared"
