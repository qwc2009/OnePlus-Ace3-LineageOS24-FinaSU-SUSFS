#!/usr/bin/env bash
set -euo pipefail
# Optional KernelPatch KPM loader integration.
#
# FinaSU v2.2.3 Built-In has no kernel-side KPM loader and no CONFIG_KPM
# Kconfig symbol consumed by its build. The real KPM loader is the KernelPatch
# image (kpimg), which is injected into the final built Image by kptools.
#
# ENABLE_KPM=true  -> download+verify locked kptools/kpimg, patch Image with kpimg,
#                     record kpm-proof.json.
# ENABLE_KPM=false -> complete skip: no lock fields read, no download, no sha256
#                     check, no kptools invocation, Image untouched. A skip record
#                     (kpm-disabled.json) is written so verify_kpm.sh can prove the
#                     Image was not touched by this stage.
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK_FILE="${LOCK_FILE:-$ROOT_DIR/locks/sources.json}"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
OUT_DIR="${OUT_DIR:-$WORK_DIR/out}"
IMAGE="${IMAGE:-$OUT_DIR/arch/arm64/boot/Image}"
ARTIFACTS="$WORK_DIR/artifacts"
ENABLE_KPM="${ENABLE_KPM:-false}"
die() { echo "error: $*" >&2; exit 1; }

case "$ENABLE_KPM" in
    true|false) ;;
    *) die "ENABLE_KPM must be true or false (got '$ENABLE_KPM')" ;;
esac
[[ -f "$IMAGE" ]] || die "kernel Image missing: $IMAGE"
mkdir -p "$ARTIFACTS"

if [[ "$ENABLE_KPM" == "false" ]]; then
    rm -f "$ARTIFACTS/kpm-proof.json" "$ARTIFACTS/kpm-superkey.txt" \
        "$ARTIFACTS/kpm-patch-info.txt" "$ARTIFACTS/kpm-patch-info-verify.txt" \
        "$OUT_DIR/arch/arm64/boot/Image.pre-kpm" "$OUT_DIR/arch/arm64/boot/Image.kpm-tmp"
    image_sha="$(sha256sum "$IMAGE" | awk '{print $1}')"
    python3 - "$ARTIFACTS/kpm-disabled.json" "$image_sha" <<'PY'
import json, sys
out = {
    "enabled": False,
    "skipped": True,
    "stage": "apply_kpm.sh",
    "reason": "ENABLE_KPM=false: KernelPatch assets not downloaded, kptools not invoked, Image untouched",
    "image_sha256": sys.argv[2],
}
with open(sys.argv[1], "w") as f:
    json.dump(out, f, indent=2, sort_keys=True)
    f.write("\n")
PY
    echo "[ok] ENABLE_KPM=false: KernelPatch integration skipped (no download, no kptools, Image untouched)"
    exit 0
fi

KP_TAG="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.tag)"
KP_COMMIT="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.commit)"
KP_BASE_URL="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.release_base_url)"
KP_DIR="${KP_DIR:-$WORK_DIR/toolchain/kernelpatch-${KP_TAG}}"
KPTOOLS="$KP_DIR/kptools-linux"
KPIMG="$KP_DIR/kpimg-linux"
KPTOOLS_SHA="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.kptools_linux.sha256)"
KPIMG_SHA="$(python3 "$ROOT_DIR/scripts/read_lock.py" "$LOCK_FILE" kernelpatch.kpimg_linux.sha256)"

mkdir -p "$KP_DIR"
rm -f "$ARTIFACTS/kpm-disabled.json"

fetch_asset() {
    local url="$1" file="$2" sha="$3"
    if [[ ! -f "$file" ]]; then
        curl -fsSL --retry 3 --retry-delay 2 -o "$file" "$url" || die "download failed: $url"
    fi
    local actual
    actual="$(sha256sum "$file" | awk '{print $1}')"
    if [[ "$actual" != "$sha" ]]; then
        rm -f "$file"
        die "sha256 mismatch for $file (from $url): got $actual want $sha"
    fi
}
fetch_asset "$KP_BASE_URL/kptools-linux" "$KPTOOLS" "$KPTOOLS_SHA"
fetch_asset "$KP_BASE_URL/kpimg-linux" "$KPIMG" "$KPIMG_SHA"
chmod 755 "$KPTOOLS"
kpimg_version="$("$KPTOOLS" -v -k "$KPIMG" | tr -d '[:space:]')"
[[ -n "$kpimg_version" ]] || die "failed to read kpimg version from $KPIMG"

superkey_source="provided"
if [[ -z "${KPM_SUPERKEY:-}" ]]; then
    command -v openssl >/dev/null || die "openssl is required to generate a KPM superkey"
    KPM_SUPERKEY="$(openssl rand -hex 16)"
    umask 077
    printf '%s\n' "$KPM_SUPERKEY" > "$ARTIFACTS/kpm-superkey.txt"
    chmod 600 "$ARTIFACTS/kpm-superkey.txt"
    superkey_source="generated"
    echo "[warn] KPM_SUPERKEY not provided; generated a random superkey (stored in artifacts, not printed)"
else
    [[ "${#KPM_SUPERKEY}" -ge 12 ]] || die "KPM_SUPERKEY too short (min 12 characters)"
fi
pre_sha="$(sha256sum "$IMAGE" | awk '{print $1}')"
patched_tmp="$OUT_DIR/arch/arm64/boot/Image.kpm-tmp"
rm -f "$patched_tmp" "$OUT_DIR/arch/arm64/boot/Image.pre-kpm"
"$KPTOOLS" -p -i "$IMAGE" -k "$KPIMG" -s "$KPM_SUPERKEY" -o "$patched_tmp" \
    || die "kptools failed to patch Image with kpimg"
[[ -f "$patched_tmp" ]] || die "kptools did not produce patched image"
"$KPTOOLS" -l -i "$patched_tmp" > "$ARTIFACTS/kpm-patch-info.txt" 2>&1
grep -qx 'patched=true' "$ARTIFACTS/kpm-patch-info.txt" \
    || die "patched Image does not report patched=true"
cp "$IMAGE" "$OUT_DIR/arch/arm64/boot/Image.pre-kpm"
mv "$patched_tmp" "$IMAGE"
post_sha="$(sha256sum "$IMAGE" | awk '{print $1}')"
python3 - "$ARTIFACTS/kpm-proof.json" "$KP_TAG" "$KP_COMMIT" "$KPTOOLS_SHA" "$KPIMG_SHA" \
    "$kpimg_version" "$pre_sha" "$post_sha" "$superkey_source" <<'PY'
import json, sys
p = sys.argv[1]
proof = {
    "enabled": True,
    "integration": "KernelPatch kpimg static image patch (kptools -p)",
    "kernelpatch_tag": sys.argv[2],
    "kernelpatch_commit": sys.argv[3],
    "kptools_linux_sha256": sys.argv[4],
    "kpimg_linux_sha256": sys.argv[5],
    "kpimg_version_hex": sys.argv[6],
    "image_pre_patch_sha256": sys.argv[7],
    "image_sha256": sys.argv[8],
    "superkey_source": sys.argv[9],
    "superkey_file": "work/artifacts/kpm-superkey.txt" if sys.argv[9] == "generated" else None,
}
with open(p, "w") as f:
    json.dump(proof, f, indent=2, sort_keys=True)
    f.write("\n")
PY
echo "[ok] KernelPatch KPM loader injected into Image (kpimg ${kpimg_version}, superkey ${superkey_source})"
