#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
KERNEL_DIR="${KERNEL_DIR:-$WORK_DIR/kernel}"
OUT_DIR="${OUT_DIR:-$WORK_DIR/out}"
CLANG_DIR="${CLANG_DIR:-$WORK_DIR/toolchain/clang-r450784e}"
JOBS="${JOBS:-2}"
export PATH="$CLANG_DIR/bin:$PATH"
"$ROOT_DIR/scripts/merge_kernel_config.sh"
"$ROOT_DIR/scripts/check_lto_config.sh" "$OUT_DIR/.config"
MAKE=(make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 LLVM=1 LLVM_IAS=1 -j"$JOBS")
"${MAKE[@]}" INSTALL_HDR_PATH="$OUT_DIR/usr" headers_install
[[ -f "$OUT_DIR/usr/include/linux/unistd.h" ]] || { echo "error: preinit UAPI headers missing" >&2; exit 1; }
# Manager signature and preinit guard are explicit build inputs.
# shellcheck disable=SC1091
source "$ROOT_DIR/config/manager-signature.env"
"${MAKE[@]}" \
  KSU_REQUIRE_PREINIT="${KSU_REQUIRE_PREINIT:-1}" \
  KSU_EXPECTED_SIZE="${KSU_EXPECTED_SIZE}" \
  KSU_EXPECTED_HASH="${KSU_EXPECTED_HASH}" Image
"${MAKE[@]}" CONFIG_OPLUS_DEVICE_DTBS=y CONFIG_ASTON_DTB=y dtbs
[[ -f "$OUT_DIR/arch/arm64/boot/Image" ]] || { echo "error: kernel Image missing" >&2; exit 1; }
echo "[ok] kernel Image and dtbs built"
