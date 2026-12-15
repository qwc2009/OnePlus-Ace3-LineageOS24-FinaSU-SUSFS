#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
AK3_DIR="${AK3_DIR:-$WORK_DIR/anykernel3}"
OUT_DIR="${OUT_DIR:-$WORK_DIR/out}"
IMAGE="${IMAGE:-$OUT_DIR/arch/arm64/boot/Image}"
AK3_ANY="${AK3_ANY:-$ROOT_DIR/packaging/anykernel/anykernel.sh}"
STAGE="$WORK_DIR/anykernel-stage"
ARTIFACTS="$WORK_DIR/artifacts"

for tool in zip unzip sha256sum git; do
    command -v "$tool" >/dev/null || { echo "error: required tool missing: $tool" >&2; exit 1; }
done
[[ -f "$IMAGE" ]] || { echo "error: kernel Image missing: $IMAGE" >&2; exit 1; }
[[ -f "$AK3_ANY" ]] || { echo "error: anykernel.sh missing: $AK3_ANY" >&2; exit 1; }
[[ -f "$AK3_DIR/META-INF/com/google/android/update-binary" ]] || { echo "error: AnyKernel3 checkout missing: $AK3_DIR" >&2; exit 1; }
[[ -f "$AK3_DIR/tools/ak3-core.sh" ]] || { echo "error: AnyKernel3 tools/ak3-core.sh missing" >&2; exit 1; }

rm -rf "$STAGE" "$ARTIFACTS"
mkdir -p "$STAGE" "$ARTIFACTS"
( cd "$AK3_DIR" && tar --exclude=./.git --exclude=./.github --exclude=./README.md -cf - . ) | tar -C "$STAGE" -xf -
cp "$AK3_ANY" "$STAGE/anykernel.sh"
cp "$IMAGE" "$STAGE/Image"
chmod 755 "$STAGE/META-INF/com/google/android/update-binary"
find "$STAGE/tools" -maxdepth 1 -type f -perm -u+x -exec chmod 755 {} +

sha="$(git -C "$WORK_DIR/kernel" rev-parse --short=8 HEAD 2>/dev/null || echo unknown)"
zip_name="OnePlus-Ace3-astonc-LineageOS24-FinaSU-v2.0.5-SUSFS-v2.4.0-${sha}.zip"
(cd "$STAGE" && zip -q -r -9 "$ARTIFACTS/$zip_name" .)

# Validate archive contents and kernel payload before publishing artifacts.
zip_path="$ARTIFACTS/$zip_name"
for entry in anykernel.sh Image tools/ak3-core.sh META-INF/com/google/android/update-binary META-INF/com/google/android/updater-script; do
    if ! unzip -Z1 "$zip_path" | grep -Fxq "$entry"; then
        echo "error: packaged zip missing $entry" >&2
        rm -f "$zip_path"
        exit 1
    fi
done
image_size="$(stat -c%s "$IMAGE")"
zipped_size="$(unzip -p "$zip_path" Image | wc -c | tr -d ' ')"
if [[ "$image_size" != "$zipped_size" ]]; then
    echo "error: Image size mismatch in zip: $image_size != $zipped_size" >&2
    rm -f "$zip_path"
    exit 1
fi
(cd "$ARTIFACTS" && sha256sum "$zip_name" > "$zip_name.sha256")
echo "[ok] packaged $zip_path ($image_size bytes Image)"
