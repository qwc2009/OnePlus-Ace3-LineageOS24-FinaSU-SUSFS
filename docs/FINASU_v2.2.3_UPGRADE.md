# FinaSU v2.1.1 → v2.2.3 升级记录

## 锁定信息

- 原锁定：FinaSU `v2.1.1` / `19ab34b16668c09dc62a544b1d6f500712c61807`
- 新锁定：FinaSU `v2.2.3` / `b044a4626e2877296747018138ed328c0006a7fa`
- 官方 Release：`https://github.com/LyraVoid/FinaSU/releases/tag/v2.2.3`（发布于 `2026-12-29T15:37:34Z`，`prerelease=false`）
- 上游 tag：轻量/附注 tag `v2.2.3` 对象 `8081086304d2f1151ead349480e045495fb74802` 指向提交 `b044a4626e2877296747018138ed328c0006a7fa`
- 中间稳定版本（均已发布）：`v2.2.0`（`2026-12-24T17:03:26Z`）、`v2.2.1`（`2026-12-27T13:43:57Z`）、`v2.2.2`（`2026-12-28T15:31:10Z`）、`v2.2.3`（`2026-12-29T15:37:34Z`）
- 上游 v2.2.0–v2.2.3 Release 要点：管理器应用内更新、WebUI 修复、ksud 只在内置 Zygisk 确认注入时才传 `ZYGISK_ENABLED`、安装页高级选项、自动安全模式（连续两次未完成开机后禁用模块）、NoMount 协议 v24、NoMount 驱动 v2.4.1；驱动侧：`CONFIG_KSU_SUSFS_SUS_PATH=y` 时不再包含独立 path hiding 后端，`uapi` 维持 7，2.0.2+ 驱动继续可用，内嵌 ksud 2.2.3，同签名覆盖安装数据保留。

## 1. 文件级改动审查（v2.1.1 → v2.2.3）

比对方式：官方 v2.2.3 源码树（`/tmp/fina_v223_git` 稀疏检出 kernel/uapi/scripts，tag `v2.2.3`）与 v2.1.1 解包树逐文件比对；GitHub compare API 交叉核对（ahead 27 / behind 0 / total_commits 27）。

内核侧、UAPI 与测试（本仓库构建路径直接相关的全部文件）：

| 范围 | 变化 |
| --- | --- |
| `kernel/Kbuild` | 新增 `kernelsu-objs += feature/path_hide.o` |
| `kernel/Makefile` | `KMI` 判断改为按 `include/config/kernel.release` 判断 Linux ≥ 6.13 才使用 `MO=`（LKM 构建辅助，不影响本仓库 Built-In 路径） |
| `kernel/feature/path_hide.c`、`path_hide.h`、`path_hide_syscalls.h` | **新增**：独立的路径隐藏后端，仅 `#if defined(__aarch64__) && !defined(CONFIG_KSU_SUSFS_SUS_PATH)` 才启用实现；在 `CONFIG_KSU_SUSFS_SUS_PATH=y` 时仅保留兼容外壳 |
| `kernel/core/init.c` | 接入 `ksu_path_hide_init()` / `ksu_path_hide_exit()` |
| `kernel/supercall/dispatch.c` | 注册 `KSU_IOCTL_PATH_HIDE` handler（`do_path_hide`，权限 `manager_or_root`） |
| `kernel/feature/selinux_hide.c` | 大量更新（593 diff 行）：live sid2str 缓存共享、backup policy 校验、`resolve_access_context_sid`、`READ_ONCE(orig_*)`、6.4+ `security_sid_to_context` 兼容宏等 |
| `kernel/hook/lsm_hook.h/.c` | `KSU_LSM_HOOK_INIT` 增加可选 `__VA_ARGS__`；新增 `keep_original`、`ksu_lsm_hook_probe()`；`ksu_lsm_unhook()` 返回 int 并做回滚/并发保护 |
| `kernel/selinux/rules.c` | `ksu_set_original_types` 改用 `backup_sepolicy` 的 policydb 保存原始类型元数据 |
| `kernel/selinux/sepolicy.c` | 436 diff 行：原始类型元数据改用 seqlock 保护、backup/incompatible watermark 校验、`sym_prefix_names_match` / `ebitmap_prefix_matches` 等 |
| `uapi/path_hide.h` | **新增**：`KSU_PATH_HIDE_PATH_MAX=1024`、`KSU_PATH_HIDE_MAX_RULES=256`、8 个 op，`struct ksu_path_hide_cmd` 大小 1052 字节 |
| `uapi/supercall.h` | `#include "uapi/path_hide.h"`；新增 `KSU_IOCTL_PATH_HIDE = _IOWR('K', 38, struct ksu_path_hide_cmd)` = `0xc41c4b26`；其余编号不变；`KERNEL_SU_UAPI_VERSION` 仍为 `7` |
| `kernel/Kconfig`、`kernel/setup.sh`、`scripts/**`（含 `scripts/tests/preinit_uapi.c`、`test_dynamic_compat.py`） | **零变化** |
| 其余目录 | `manager/`（M3E/COUI/安全模式/高级安装选项 UI）、`userspace/ksud`、`userspace/nomount`（v2.4.1）、`userspace/folkzygisk`、`website/` 等——本仓库不构建这些组件（ksud 由管理器 APK 内置提供） |

## 2. UAPI / ioctl / 接口变化

| 接口 | v2.1.1 | v2.2.3 |
| --- | --- | --- |
| `KERNEL_SU_UAPI_VERSION` | 7 | 7（未变） |
| `KSU_IOCTL_CHECK_FASTBOOTD` | `0x80004b17`（编号 23） | 未变 |
| `KSU_IOCTL_GET_UID_POLICY_SNAPSHOT` | `0xc0204b18`（编号 24） | 未变 |
| `KSU_IOCTL_GET_UID_POLICY_EVENT_FD` | `0x40104b19`（编号 25） | 未变 |
| `KSU_IOCTL_DYNAMIC_MANAGER_COMPAT` | `0xc1a04b25`（编号 37） | 未变 |
| `KSU_IOCTL_GET_FULL_VERSION_COMPAT` | `0x80004b64`（编号 100） | 未变 |
| `KSU_IOCTL_PATH_HIDE` | 无 | **新增 `0xc41c4b26`（编号 38，size 1052）** |

- UID Policy Snapshot / Change Notification 相关 ioctl 编号与结构体（v2.1.1 恢复的 24/25）**无变化**；`preinit_uapi.c` 的 6 项断言与本项目宿主编译运行仍通过（`KSU_IOCTL_GET_UID_POLICY_SNAPSHOT=0xc0204b18`、`KSU_IOCTL_GET_UID_POLICY_EVENT_FD=0x40104b19` 等）。
- `KSU_IOCTL_PATH_HIDE` 编号 38 与现有编号（1–37、100）无冲突；`struct ksu_path_hide_cmd` 大小 1052 字节（`0x41c`），宿主编译实测 `UAPI=7 PATH_HIDE=0xc41c4b26 size=1052 MAX_RULES=256`。
- **路径隐藏行为**：本项目 `config/finasu-builtin.config` 启用 `CONFIG_KSU_SUSFS=y` + `CONFIG_KSU_HOOK_SUSFS_INLINE=y`，`kernel/Kconfig` 中 `CONFIG_KSU_SUSFS_SUS_PATH` 默认 `y`（`olddefconfig` 生效），因此 FinaSU v2.2.3 新增的独立 path_hide 后端（`kernel/feature/path_hide.c` 的实现部分）被 `#if !defined(CONFIG_KSU_SUSFS_SUS_PATH)` 编译排除，路径隐藏继续由 SUSFS 接管——与 Release 说明一致；`KSU_IOCTL_PATH_HIDE` handler 仍注册，供管理器查询兼容状态。
- `config/finasu-builtin.config`、`config/thinlto.config`、`config/manager-signature.env` 无需修改（`Kconfig` 零变化）。

## 3. SUSFS 同步

- 上游分支 `gki-android13-5.15` 最新：`9817513a5b7319c90837c9e2c1a5323cc035d271`（`2026-12-31`，本仓库原锁定 `c3ab23fd300e98c7a6a35549043ce19fed93bc47`，相隔 8 个提交）；版本号仍为 `v2.4.0`（`kernel_patches/include/linux/susfs.h`）。
- 上游 8 个提交中，真正影响内核补丁的改动：
  1. `kernel_patches/fs/susfs.c`（`9817513a`）：`susfs_is_inode_sus_path()` 对 root allowed apps（`!current->seccomp.mode`）不隐藏；其余为缩进/注释对齐；
  2. `kernel_patches/50_add_susfs_in_gki-android13-5.15.patch`（`dda7ee78`）：`selinuxfs.c` 的 `fake_status` 改为 `READ_ONCE(fake_status)` / `WRITE_ONCE(filp->private_data, fake_status)`；
  3. 其余提交只改 `kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch`（KernelSU 侧 sulog 泄漏、sucompat sulog 时序、版本显示移至 Kbuild、seccomp 警告等），本项目由 FinaSU 的 `kernel/extension/susfs.c` 提供驱动侧衔接，不引入该 KernelSU 补丁。
- 候选补丁 `patches/susfs/50_add_susfs_android13-5.15_astonc.patch` 已同步上述内核侧修复，并顺带修正上游指出的 `void susfs_init(void) {\` 异常行尾反斜杠；新 SHA-256：`d36aacc15a0616acac6069db0b61dd182768d9f9a5afdae4a758549dbf77691c`。
- `locks/sources.json`：`susfs.commit` → `9817513a5b7319c90837c9e2c1a5323cc035d271`，`candidate_patch_sha256` → `d36aacc1…7691c`；`contract_master_commit` 保持 `ec03d0c73b821afa1d5037d6d493216f59744fcb`。
- 兼容性结论：SUSFS 最新 `gki-android13-5.15` 与 Linux 5.15.227（内核锁定 `b12f70fa997a3b9081df8ed64751a3f73ed58bb4`）及 FinaSU v2.2.3 Inline 集成实测通过。

## 4. 上游其它组件检查

| 组件 | 当前锁定 | 上游 `lineage-24.0` 最新 | 结论 |
| --- | --- | --- | --- |
| 内核 `android_kernel_oneplus_sm8550` | `b12f70fa997a3b9081df8ed64751a3f73ed58bb4` | 同左（无更新） | 无需同步 |
| 设备 `android_device_oneplus_astonc` | `9b66d5b8e22339329064ad14007b86ac62747cc9` | 同左（无更新） | 无需同步 |
| `android_device_oneplus_sm8550-common` | `874a7347bf9259b8cef85a159d803806ece48379` | `cf97db096991`（1 提交，`common.mk +1`：`sm8550-common: Build nrmodeswitcher`） | 不参与内核 Image/DTB/DTBO 编译，也不涉及内核配置或模块 ABI；本次不同步锁定，避免引入无关变量 |
| `android_kernel_oneplus_sm8550-devicetrees` | `52c8ba59b1451707d0c9d666887d8ed7bea51a0a` | 同左（无更新） | DTB/DTBO 无变化，无需同步 |
| `android_kernel_oneplus_sm8550-modules` | `9c16bd242fa00a4508c98908160602a314f20f0d` | 同左（无更新） | 模块源码无变化，无需同步 |

因此 DTB、DTBO、内核配置、模块 ABI 均无上游变化；ThinLTO 配置（`config/thinlto.config`）与 AnyKernel3、KPM 流程保持不变。

## 5. 管理器 APK

- 资产：`FinaSU_v2.2.3_33475-release.apk`
- size：`31657073`（与 GitHub Release API 报告一致）
- SHA-256：`8bc2cf2505a3f74cc3ae2b2c13b5c24ac88ef39070858888149109c790e8741c`（GitHub asset digest 与本地完整文件实测一致）
- 签名证书：v2 Signing Block 证书 DER 长度 `0x2cc`、SHA-256 `2d89b50aaf1db013c2b6738f973f48b62ea21a3a8d7216bfec3521065d448458`（与 v2.1.1/v2.0.6 实测一致）→ `config/manager-signature.env` 不需要修改
- 覆盖安装新 APK 时签名一致、数据保留；首页应显示 `33475-7`；内嵌 ksud 2.2.3。

## 6. 本地验证结果

验证基准：干净 Linux 5.15.227 树（`5d280e26` + `target_kernel.diff` 得到 `b12f70fa` 文件状态）临时 worktree，不修改项目分支外内容。

1. `sh kernel/setup.sh --dir <FinaSU v2.2.3>`：成功（`drivers/kernelsu` 符号链接、`drivers/Makefile`、`drivers/Kconfig`）。
2. FinaSU v2.2.3 源码整合 + 新候选 SUSFS 补丁：`git apply --check` rc 0，`git apply` rc 0。
3. `drivers/kernelsu/tools/check_susfs_inline.sh <kernel>`：PASS（`SUSFS Inline: direct entry-point check passed`）；补丁树中实测存在 `fs/susfs.c: if (!current->seccomp.mode)` 与 `security/selinux/selinuxfs.c: READ_ONCE(fake_status)`。
4. FinaSU v2.2.3 自带 `scripts/tests/test_dynamic_compat.py`：`Ran 1 test ... OK`。
5. FinaSU v2.2.3 自带 `scripts/tests/preinit_uapi.c`：宿主 gcc 编译通过，运行 rc 0。
6. `uapi/path_hide.h` 宿主编译实测：`UAPI=7 PATH_HIDE=0xc41c4b26 size=1052 MAX_RULES=256`。
7. `scripts/*.sh` 全部 `bash -n` 通过；`locks/sources.json` JSON 解析通过。
8. AnyKernel3 打包模拟通过：
   - 普通：`OnePlus-Ace3-astonc-LineageOS24-FinaSU-v2.2.3-SUSFS-v2.4.0-<sha>.zip`
   - KPM：同名 `-KPM.zip`，`kernel.string=LineageOS 24 FinaSU v2.2.3 Built-In + SUSFS v2.4.0 Inline + KPM`
   - 均生成同名 `.sha256`。
9. 仓库内版本字符串检查：`config/`、`scripts/`、`packaging/`、`README.md`、`docs/BUILD.md`、`docs/KPM.md`、`docs/SUSFS_COMPATIBILITY.md` 已切换为 v2.2.3 / 新 SUSFS 提交；历史升级文档保留旧版本记录。

**验证边界**：本地无锁定 Clang `r450784e`、`ld.lld`、`pahole`，以上为静态、集成准备层与单测验证，不等同于真实 GitHub Actions 编译、AnyKernel3 真机刷入与运行验证。

## 7. 修改文件清单

- `locks/sources.json`
- `patches/susfs/50_add_susfs_android13-5.15_astonc.patch`
- `patches/susfs/PROVENANCE.md`
- `scripts/integrate_finasu.sh`
- `scripts/package_anykernel3.sh`
- `scripts/apply_kpm.sh`
- `scripts/verify_kpm.sh`
- `packaging/anykernel/anykernel.sh`
- `docs/BUILD.md`
- `docs/KPM.md`
- `docs/SUSFS_COMPATIBILITY.md`
- `README.md`
- 新增 `docs/FINASU_v2.2.3_UPGRADE.md`

## 8. 升级与刷机配套

1. 内核（FinaSU v2.2.3 Built-In 驱动）与 `FinaSU_v2.2.3_33475-release.apk` 配套使用；`uapi` 仍为 7，2.0.2+ 驱动保持兼容，但新功能（高级安装选项、安全模式、path hide 状态等）需要新管理器。
2. 刷入 AnyKernel3 ZIP 后，覆盖安装 `FinaSU_v2.2.3_33475-release.apk`，确认首页显示 `33475-7`。
3. 不要混用旧 ksud 与新驱动；本仓库不构建 ksud，ksud 由 APK 内置（2.2.3）。
4. 保留现有 ThinLTO、AnyKernel3、可选 KPM 开关；未引入 SukiSU-Nova 代码/驱动/脚本。
5. 不发布 Release、不删除历史版本与历史构建记录。

## 9. 尚未解决的问题

- 真实 GitHub Actions 编译（Image、DTB、AnyKernel3 ZIP）尚未在本环境执行，需维护者手动触发 `workflow_dispatch`，构建后检查产物、SHA-256 与日志。
- 真机启动、FinaSU Root、UID Policy、SUSFS Inline 与 KPM 功能待真机验证。
- `sm8550-common` 上游有 1 个非内核提交（`nrmodeswitcher`），本次未同步，留待设备侧构建需求确认。
