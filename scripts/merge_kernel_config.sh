#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
KERNEL_DIR="${KERNEL_DIR:-$WORK_DIR/kernel}"
OUT_DIR="${OUT_DIR:-$WORK_DIR/out}"
CLANG_DIR="${CLANG_DIR:-$WORK_DIR/toolchain/clang-r450784e}"
[[ -x "$CLANG_DIR/bin/clang" ]] || { echo "error: toolchain missing" >&2; exit 1; }
[[ -L "$KERNEL_DIR/drivers/kernelsu" ]] || { echo "error: FinaSU missing" >&2; exit 1; }
export PATH="$CLANG_DIR/bin:$PATH"
mkdir -p "$OUT_DIR"
MAKE=(make -C "$KERNEL_DIR" O="$OUT_DIR" ARCH=arm64 LLVM=1 LLVM_IAS=1)
"${MAKE[@]}" gki_defconfig
(cd "$KERNEL_DIR" && ./scripts/kconfig/merge_config.sh -m -O "$OUT_DIR" \
  "$OUT_DIR/.config" \
  arch/arm64/configs/vendor/kalama_GKI.config \
  arch/arm64/configs/vendor/oplus/kalama_GKI.config \
  arch/arm64/configs/vendor/debugfs.config \
  "$ROOT_DIR/config/finasu-builtin.config" \
  "$ROOT_DIR/config/thinlto.config")
"${MAKE[@]}" olddefconfig
# Force the required deterministic overrides and resolve dependencies.
"$KERNEL_DIR/scripts/config" --file "$OUT_DIR/.config" \
  --enable KSU --enable KPROBES --enable KALLSYMS_ALL --enable EXT4_FS \
  --enable HEADERS_INSTALL --enable THREAD_INFO_IN_TASK --enable KSU_SUSFS \
  --disable KSU_HOOK_TRACEPOINT --enable KSU_HOOK_SUSFS_INLINE \
  --enable KSU_SUSFS_PRIORITY_UID_FILTER \
  --enable LTO_CLANG --enable LTO_CLANG_THIN --disable LTO_NONE --disable LTO_CLANG_FULL
"${MAKE[@]}" olddefconfig
for sym in KSU KPROBES KALLSYMS_ALL EXT4_FS HEADERS_INSTALL THREAD_INFO_IN_TASK KSU_SUSFS KSU_HOOK_SUSFS_INLINE KSU_SUSFS_PRIORITY_UID_FILTER; do
    grep -qx "CONFIG_${sym}=y" "$OUT_DIR/.config" || { echo "error: CONFIG_${sym}=y missing" >&2; exit 1; }
done
grep -qx '# CONFIG_KSU_HOOK_TRACEPOINT is not set' "$OUT_DIR/.config" || { echo "error: conflicting tracepoint backend enabled" >&2; exit 1; }
"$ROOT_DIR/scripts/check_lto_config.sh" "$OUT_DIR/.config"
echo "[ok] final .config contains FinaSU Built-In + SUSFS Inline + ThinLTO"
