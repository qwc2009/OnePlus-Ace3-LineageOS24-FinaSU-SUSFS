# 内核锁定更新：5d280e26 → b12f70fa（Linux 5.15.227）

## 1. 锁定信息

- 原锁定：`LineageOS/android_kernel_oneplus_sm8550` @ `5d280e265c5e2f65ada832b386952b5f38d02c92`（Linux 5.15.227）
- 新锁定：`LineageOS/android_kernel_oneplus_sm8550` @ `b12f70fa997a3b9081df8ed64751a3f73ed58bb4`（Linux 5.15.227，分支 `lineage-24.0`）
- 关系：`5d280e26` 是 `b12f70fa` 的直接祖先，ahead 9 / behind 0，快进合并，无冲突。
- 设备仓库、common_device、devicetrees、modules、SUSFS、AnyKernel3、Clang 工具链与 KernelPatch 锁定均不变。

## 2. 上游 9 个提交

- `d0b79d237caf`：`usb: dwc3: gadget: keep kretprobe ...`（dwc3 gadget noinline 调整）
- 7 个 thermal BACKPORT 提交（`drivers/thermal/gov_step_wise.c`、`thermal_core.c/.h`、`thermal_helpers.c`、`include/linux/thermal.h`）：trip 阈值跟踪、governor 锁定等
- `b12f70fa997a`：合并提交

## 3. 文件级变化（6 个文件）

| 文件 | 变化 |
| --- | --- |
| `drivers/thermal/gov_step_wise.c` | thermal BACKPORT |
| `drivers/thermal/thermal_core.c` | thermal BACKPORT |
| `drivers/thermal/thermal_core.h` | thermal BACKPORT |
| `drivers/thermal/thermal_helpers.c` | thermal BACKPORT |
| `drivers/usb/dwc3/gadget.c` | `+5/−5`（noinline） |
| `include/linux/thermal.h` | `+4/−2`（`ANDROID_KABI_RESERVE(1)` → `ANDROID_KABI_USE(1, int *trip_thresholds)`） |

## 4. 与 FinaSU / SUSFS 的兼容性

- SUSFS 候选补丁涉及 31 个文件，与上述 6 个文件零交集，无需调整补丁内容。
- FinaSU v2.1.1 内核侧无新增依赖；`kernel/Kconfig`、`kernel/Kbuild`、`kernel/setup.sh` 无变化。
- 构建配置 `config/finasu-builtin.config`、`config/thinlto.config`、`config/manager-signature.env` 无需改动。
- BTF 依赖项 `CONFIG_DEBUG_INFO_BTF=y`、`CONFIG_MODULE_ALLOW_BTF_MISMATCH=y` 仍在 `gki_defconfig`。

## 5. 验证结果

在干净 Linux 5.15.227 树（`5d280e26` + `target_kernel.diff` 精确再现 `b12f70fa` 状态）临时 worktree 上执行：

1. `git apply target_kernel.diff`：成功（对应 6 个文件）。
2. `sh kernel/setup.sh --dir <FinaSU v2.1.1>`：成功，`drivers/kernelsu` 符号链接、`drivers/Makefile`、`drivers/Kconfig` 集成正常。
3. `git apply --check` / `git apply` 仓库 `patches/susfs/50_add_susfs_android13-5.15_astonc.patch`：成功。
4. `drivers/kernelsu/tools/check_susfs_inline.sh <kernel>`：PASS（`SUSFS Inline: direct entry-point check passed`）。
5. FinaSU v2.1.1 自带 `scripts/tests/test_dynamic_compat.py`：`Ran 1 test ... OK`。

## 6. 涉及修改文件

- `locks/sources.json`：`kernel.commit` → `b12f70fa997a3b9081df8ed64751a3f73ed58bb4`
- `patches/susfs/PROVENANCE.md`：目标内核更新，并记录前目标与文件集无交集
- `docs/SOURCE_AUDIT.md`：内核锁定说明更新
- `docs/SUSFS_COMPATIBILITY.md`：验证基准提交更新
- `docs/FINASU_v2.1.1_UPGRADE.md`：验证基准与未解决项更新
- 新增本文件

## 7. 尚未解决的问题

- 真实 GitHub Actions 编译（Image、DTB、AnyKernel3 ZIP）尚未在本环境执行；需维护者手动触发 `workflow_dispatch`。
- 真机启动、FinaSU Root、SUSFS、KPM 功能待验证。
