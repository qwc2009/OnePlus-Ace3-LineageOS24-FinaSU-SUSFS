#!/usr/bin/env bash
set -euo pipefail
# KPM integration verify gate.
# ENABLE_KPM=true  -> verify KPM implementation (KernelPatch image patch), required
#                     kernel config (KALLSYMS/KALLSYMS_ALL/KSU) and Image state.
# ENABLE_KPM=false -> verify KPM is NOT enabled (unpatched Image, no KPM proof,
#                     no bogus CONFIG_KPM in .config).
# Any failure terminates the build.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK_FILE="${LOCK_FILE:-$ROOT_DIR/locks/sources.json}"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
OUT_DIR="${OUT_DIR:-$WORK_DIR/out}"
IMAGE="${IMAGE:-$OUT_DIR/arch/arm64/boot/Image}"
CONFIG_FILE="${CONFIG_FILE:-$OUT_DIR/.config}"
ARTIFACTS="$WORK_DIR/artifacts"
ENABLE_KPM="${ENABLE_KPM:-false}"
KP_TAG="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.tag)"
KP_DIR="${KP_DIR:-$WORK_DIR/toolchain/kernelpatch-${KP_TAG}}"
KPTOOLS="$KP_DIR/kptools-linux"
KPIMG="$KP_DIR/kpimg-linux"
KPTOOLS_SHA="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.kptools_linux.sha256)"
KPIMG_SHA="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.kpimg_linux.sha256)"

die() { echo "error: $*" >&2; exit 1; }

case "$ENABLE_KPM" in
    true|false) ;;
    *) die "ENABLE_KPM must be true or false (got '$ENABLE_KPM')" ;;
esac

[[ -f "$IMAGE" ]] || die "kernel Image missing: $IMAGE"
[[ -f "$CONFIG_FILE" ]] || die "kernel .config missing: $CONFIG_FILE"
[[ -x "$KPTOOLS" && -f "$KPIMG" ]] || die "KernelPatch tools missing; run scripts/apply_kpm.sh first"

[[ "$(sha256sum "$KPTOOLS" | awk '{print $1}')" == "$KPTOOLS_SHA" ]] || die "kptools sha256 mismatch"
[[ "$(sha256sum "$KPIMG" | awk '{print $1}')" == "$KPIMG_SHA" ]] || die "kpimg sha256 mismatch"

config_y() { grep -qx "CONFIG_$1=y" "$CONFIG_FILE"; }

# CONFIG_KPM is not a symbol in FinaSU v2.0.5 Kconfig; a leftover entry would
# mean the config was forced against an unknown symbol and must not be trusted.
if grep -q '^CONFIG_KPM=' "$CONFIG_FILE"; then
    die "CONFIG_KPM present in .config but FinaSU v2.0.5 has no CONFIG_KPM Kconfig consumer"
fi

"$KPTOOLS" -l -i "$IMAGE" > "$ARTIFACTS/kpm-patch-info-verify.txt" 2>&1

if [[ "$ENABLE_KPM" == "true" ]]; then
    for sym in KSU KPROBES KALLSYMS KALLSYMS_ALL; do
        config_y "$sym" || die "KPM integration requires CONFIG_${sym}=y (KernelPatch requires CONFIG_KALLSYMS=y)"
    done
    grep -qx 'patched=true' "$ARTIFACTS/kpm-patch-info-verify.txt" \
        || die "ENABLE_KPM=true but Image does not report patched=true"
    [[ -f "$ARTIFACTS/kpm-proof.json" ]] || die "KPM proof missing: $ARTIFACTS/kpm-proof.json"
    image_sha="$(sha256sum "$IMAGE" | awk '{print $1}')"
    proof_sha="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["image_sha256"])' "$ARTIFACTS/kpm-proof.json")"
    [[ "$image_sha" == "$proof_sha" ]] || die "Image sha256 $image_sha does not match KPM proof $proof_sha"
    proof_kpimg="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["kpimg_linux_sha256"])' "$ARTIFACTS/kpm-proof.json")"
    [[ "$proof_kpimg" == "$KPIMG_SHA" ]] || die "KPM proof kpimg sha256 mismatch"
    echo "[ok] KPM enabled: CONFIG_KSU=y CONFIG_KPROBES=y CONFIG_KALLSYMS=y CONFIG_KALLSYMS_ALL=y; Image patched=true; proof verified"
else
    grep -qx 'patched=false' "$ARTIFACTS/kpm-patch-info-verify.txt" \
        || die "ENABLE_KPM=false but Image reports patched=true"
    [[ ! -f "$ARTIFACTS/kpm-proof.json" ]] || die "ENABLE_KPM=false but stale KPM proof exists"
    [[ ! -f "$ARTIFACTS/kpm-superkey.txt" ]] || die "ENABLE_KPM=false but stale KPM superkey artifact exists"
    echo "[ok] KPM disabled: Image patched=false; no KPM proof; CONFIG_KPM absent from .config"
fi
