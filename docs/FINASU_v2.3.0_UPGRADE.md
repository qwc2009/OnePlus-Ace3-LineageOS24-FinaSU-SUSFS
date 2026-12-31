# FinaSU v2.2.3 → v2.3.0 升级记录

## 0. 结论摘要

- 新锁定：FinaSU `v2.3.0` / `34e9932bf49b947e40475aea4b28d512b0a89777`
- 官方 Release：`https://github.com/LyraVoid/FinaSU/releases/tag/v2.3.0`（发布于 `2026-12-31T13:31:14Z`，`prerelease=false`，release id `505398901`）
- 上游 tag 对象：`895bbfd8b8a8ebc6e902ad2a5cdc955611f7072b`（annotated tag `v2.3.0`）→ 提交 `34e9932bf49b947e40475aea4b28d512b0a89777`（`kernel: Format legacy compatibility changes`，`2026-12-31T13:04:01Z`）
- 升级范围：v2.2.3 → v2.3.0 共 18 个提交、68 个文件（GitHub compare API：ahead 18 / behind 0）。
- 兼容性结论：**兼容**，未发现 v2.3.0 与现有 Linux 5.15 Built-In 集成不兼容。v2.3.0 的主要新增（Linux 4.19 / 5.4 实验性 Built-In 支持）全部通过 `kernel/compat/` 头文件与 `kernel/compat/legacy.mk` 条件编译隔离；本项目目标内核（ARM64 Linux 5.15.227）命中现代分支（详见第 3 节宏判定），SUSFS v2.4.0 Inline 未升级、候选补丁未修改，集成与 Inline 检查实测通过。
- SUSFS 保持 `v2.4.0 Inline`（上游提交 `9817513a5b7319c90837c9e2c1a5323cc035d271`，候选补丁 `d36aacc1…7691c`）不做任何升级或重写。
- 保留 ThinLTO、AnyKernel3 刷入逻辑、设备识别、安装脚本、可选 KernelPatch KPM（含 v2.2.3 分支上的 `ENABLE_KPM=false` 跳过修复）；未引入 SukiSU-Nova 或其他 Root 方案。

## 1. 上游提交清单（v2.2.3 → v2.3.0）

| 提交 | 主题 | 对本项目影响 |
| --- | --- | --- |
| `ebd52ba0` | kernel: Fix SELinux policy reads after rule updates | **关键修复**：`sepolicy.c`/`rules.c` 新增 `ksu_update_policydb_len()` 重新序列化更新 `db->len`、`ksu_write_policydb()` 动态扩容重试、`ksu_copy_policydb()` 统一复制路径；修复更新 SUS 规则后 `/sys/fs/selinux/policy` 打不开的问题。5.15 走现代分支同样生效 |
| `357eeb0e` | kernel: Record Unix timestamps for sulog events | `event_queue.c/.h` 记录 `ktime_get_real_ns()` 并新增 `KSU_EVENT_RECORD_FLAG_REALTIME`；`sulog/event.c` 头文件调整；配套 `userspace/ksud` 与管理器显示本地时间 |
| `e2e44cfa` 等 10 个 kernel 提交 | legacy 4.19/5.4 兼容、fsnotify/root mount/seccomp/uaccess/task_work 兼容、`patch_memory.c` 条件、`path_hide.c` `__NR_openat2` 与 `RESOLVE_CACHED` 条件、Kbuild/Kconfig hook 后端与 `TRACEPOINTS` 依赖 | 通过 `compat/legacy.mk` 在目标 5.15 上不定义 legacy 宏，走现代路径；`Kbuild` 新增 hook 后端检查由 `CONFIG_KSU_HOOK_SUSFS_INLINE=y` 满足 |
| `ba335cae` | ksud: Recognize KriZygisk as a Zygisk provider | 仅 userspace ksud（由 APK 内嵌提供），内核侧无变化 |
| `357eeb0e`（userspace）等 | sulog 时间戳、KriZygisk、翻译补齐、安装页/测试 | 仅管理器/ksud/网站，本仓库不构建 |
| `34e9932b` | kernel: Format legacy compatibility changes | 格式化 |

文件级（kernel/ 与 scripts/）共 37 个文件变更：`kernel/Kbuild`、`kernel/Kconfig`、新增 `kernel/compat/{compiler.h,fsnotify.h,legacy.mk,root_mount.h,selinux_policy.h,task_work.h,uaccess.h}`，修改 `kernel/core/init.c`、`feature/{kernel_umount.h,path_hide.c,selinux_hide.h,sucompat.c}`、`hook/arm64/patch_memory.c`、`infra/{event_queue.c,event_queue.h,file_wrapper.h,seccomp_cache.c,su_mount_ns.c}`、`manager/{dynamic_manager.c,pkg_observer.c}`、`policy/{allowlist.c,app_profile.c}`、`preinit/runner/nolibc/{sys.h,sys/mount.h}`、`runtime/ksud_integration.c`、`selinux/{inode.c,rules.c,selinux.c,sepolicy.c,sepolicy.h}`、`sulog/event.c`、`supercall/{dispatch.c,supercall.c}`；新增 `scripts/tests/check_kernel_compat.sh`、`scripts/tests/test_package_events.py`。`kernel/setup.sh`、`kernel/Makefile`、`kernel/uapi` 零变化，UAPI 版本仍为 7。

## 2. SELinux policy 修复核对

- 修复点：`kernel/selinux/sepolicy.c` 新增 `ksu_write_policydb()`（`policydb_write()` 返回 `-EINVAL` 且已写出字节增加时按 2 倍扩容重试，上限 `SZ_64M`）、`ksu_update_policydb_len()`（修改后重新序列化并回写 `db->len`）、`ksu_copy_policydb()`；`ksu_dup_sepolicy()` 改为基于 `ksu_copy_policydb()`。
- `kernel/selinux/rules.c`：`apply_kernelsu_rules()` 与 `handle_sepolicy()` 在策略修改完成后调用 `ksu_update_policydb_len(db)`，失败则丢弃新策略并返回；成功后再安装到 `selinux_state.policy`（5.15 现代路径使用 `selinux_state.policy_mutex`）。
- 同时修复 `add_type()`、`remove_avtab_node()`、`sym_prefix_names_match()` 的边界与错误回滚；`ksu_set_original_types()` 路径保持。
- 与本项目 SUSFS 补丁关系：SUSFS 补丁改的是 `security/selinux/{avc.c,hooks.c,selinuxfs.c,ss/services.c,status.c}` 的隐藏/钩子逻辑，与 FinaSU 的 `kernel/selinux/*` 不共享文件（无补丁冲突）；SUSFS 在 `selinux_state.policy_mutex` 路径外不拦截 FinaSU 策略更新流程，`susfs_set_batch_sid()` 仍由 `rules.c` 调用。二者已按编译前静态检查与 Inline 检查复核，真机 SELinux 行为仍需设备验证。

## 3. 5.15 目标内核条件编译判定（防 legacy 误命中）

按 `kernel/compat/legacy.mk` 的探测规则，对锁定内核树（`b12f70fa997a3b9081df8ed64751a3f73ed58bb4`，本地以 `5d280e26` + 已验证目标差异补丁复核）逐项确认：

| 探测项 | 5.15 目标树结果 | 结论 |
| --- | --- | --- |
| `security/selinux/include/security.h` 含 `policy_mutex` | 是（`struct selinux_state.policy_mutex`） | `KSU_LEGACY_SELINUX` 不定义，走现代 `selinux_state.policy`/`ksu_dup_sepolicy()` 路径 |
| `ss/services.h` 含 `policy_rwlock` | 否 | 同上 |
| `objsec.h` 含 `selinux_cred` / `selinux_inode` | 是 / 是 | `KSU_LEGACY_SELINUX_CRED` / `KSU_LEGACY_SELINUX_INODE` 不定义 |
| `policydb.h` 含 `struct flex_array *type_attr_map_array`、`avtab.h` 含 flex `htable` | 否 / 否 | `KSU_SELINUX_FLEX_TYPES` / `KSU_SELINUX_FLEX_AVTAB` 不定义，走现代数组路径 |
| `policydb.h` 含 `filename_trans_key` | 是 | `KSU_LEGACY_FILENAME_TRANS` 不定义，保留 v2.2.3 现代实现 |
| `fs/namespace.c` 含 `path_umount` / `path_mount` | 是 / 是 | `KSU_NO_PATH_UMOUNT`、`KSU_LEGACY_ROOT_MOUNT` 不定义 |
| `uaccess.h` 含 `copy_to_kernel_nofault` 与 `*_user_nofault` | 全部是 | `KSU_LEGACY_KERNEL_WRITE`/`KSU_LEGACY_USER_*` 不定义 |
| `seccomp.h` 含 `filter_count`；`arch/arm64/include/asm/seccomp.h` 含 `SECCOMP_ARCH_NATIVE_NR` | 是 / 是 | `KSU_SECCOMP_NO_FILTER_COUNT` 不定义，`seccomp_cache.c` 正常实现（非空桩） |
| `kernel/seccomp.c` 含 `seccomp_filter_release` | 是（`put_seccomp_filter` 否） | `KSU_LEGACY_SECCOMP_RELEASE` 不定义 |
| `fsnotify_backend.h` 含 `handle_inode_event` | 是 | `KSU_FSNOTIFY_GROUP_EVENT` 不定义，保留 `.handle_inode_event` |
| `task_work.h` 含 `TWA_RESUME` | 是 | `KSU_TASK_WORK_BOOL` 不定义 |
| `include/linux/uapi` `__NR_openat2` | 定义（`asm-generic/unistd.h:437`） | `path_hide.c` 条件满足；且 `CONFIG_KSU_SUSFS_SUS_PATH` 默认 `y`，独立 path_hide 后端仍被排除，由 SUSFS 接管 |
| `Kbuild` hook 后端要求 | `CONFIG_KSU_HOOK_SUSFS_INLINE=y`，`# CONFIG_KSU_HOOK_TRACEPOINT is not set` | 满足新 Kbuild 报错门禁 |
| `Kconfig` 无 `CONFIG_KPM`、`kernel/extension/` 仅 `susfs.c` | 确认 | KPM 方案（kptools 注入 kpimg）不受影响，`verify_kpm.sh` 负向门禁仍成立 |

## 4. 仓库修改清单

| 文件 | 修改 |
| --- | --- |
| `locks/sources.json` | `target.root` → `FinaSU v2.3.0 Built-In`；`finasu.tag/commit/release_published_at` → `v2.3.0` / `34e9932bf49b947e40475aea4b28d512b0a89777` / `2026-12-31T13:31:14Z`；`manager_apk` 更新为 `FinaSU_v2.3.0_33493-release.apk`（见第 5 节核对结果） |
| `scripts/integrate_finasu.sh` | 仅更新成功提示版本为 v2.3.0；集成流程（`setup.sh --dir`、符号链接与 Makefile/Kconfig 检查）不变 |
| `scripts/package_anykernel3.sh` | ZIP 名切换为 `OnePlus-Ace3-astonc-LineageOS24-FinaSU-v2.3.0-SUSFS-v2.4.0-<sha>[-KPM].zip`；其余保留 |
| `packaging/anykernel/anykernel.sh` | `kernel.string=LineageOS 24 FinaSU v2.3.0 Built-In + SUSFS v2.4.0 Inline`；设备识别与安装脚本未改 |
| `scripts/apply_kpm.sh`、`scripts/verify_kpm.sh` | 仅版本注释/报错文案 v2.2.3 → v2.3.0；KPM 逻辑与门禁不变 |
| `docs/BUILD.md`、`docs/KPM.md`、`README.md`、`docs/SUSFS_COMPATIBILITY.md` | 同步 v2.3.0、SELinux 修复说明、KPM 复核结论、SUSFS Inline 复核结果 |
| `docs/FINASU_v2.3.0_UPGRADE.md` | 新增本文件 |

未修改：`config/finasu-builtin.config`、`config/thinlto.config`、`config/manager-signature.env`（证书核对一致）、SUSFS 候选补丁、KernelPatch 锁定、kernel 源码锁、设备/DT/模块锁、AnyKernel3 逻辑、GitHub Actions 流程。

## 5. 管理器 APK / ksud / 内核驱动版本一致性

对官方 Release 资产 `FinaSU_v2.3.0_33493-release.apk` 做实测核对（与 Release API 列出信息比对）：

| 项 | 实测值 | 判定 |
| --- | --- | --- |
| 资产名 | `FinaSU_v2.3.0_33493-release.apk`（Release asset id `978225089`，`updated_at 2026-12-31T13:31:13Z`） | 对应 v2.3.0 |
| 大小 | `31698033` 字节 | 与 Release API `size` 一致 |
| SHA-256 | `d8733274721493cf10f91cbe754080de3cea0469aeef6030087f0e128b71d441` | 与 Release API `digest`（`sha256:d8733274…b71d441`）一致，并写入 `locks/sources.json` |
| 签名 | APK Signature Scheme v2（v1=false / v2=true / v3=false）；Signer #1 DN `CN=FolkSU`，RSA 2048；证书 DER 长度 `0x2cc`，证书 SHA-256 `2d89b50aaf1db013c2b6738f973f48b62ea21a3a8d7216bfec3521065d448458` | 与 `config/manager-signature.env` 的 `KSU_EXPECTED_SIZE=0x2cc` / `KSU_EXPECTED_HASH` 一致，证书未更换，`KSU_REQUIRE_PREINIT=1` 校验条件不变 |
| 管理器版本 | `classes.dex` 含 `versionName=v2.3.0`、`KernelSU/33493` | versionCode `33493`（上游规则 `30000 + commitCount`）、versionName `v2.3.0` |
| 内嵌 ksud | `lib/arm64-v8a/libksud.so`（`8541072` 字节）字符串含 `33493`、`2.3.0` | ksud 为 v2.3.0，与内核驱动同源 |
| 内核驱动版本 | `kernel/Kbuild` `KSU_VERSION = 30000 + git rev-list --count HEAD`，对锁定提交 `34e9932b` 计得 `33493` | 驱动 versionCode `33493` 与 APK/ksud 一致 |

结论：管理器 APK（v2.3.0 / 33493）、内嵌 ksud（v2.3.0 / 33493）、内核驱动（30000 + 提交计数 = 33493）三者版本一致，签名与 `config/manager-signature.env` 期望值一致，可直升覆盖安装旧管理器；禁止混用旧版管理器/ksud。

其他 Release 资产（`FinaSU_v2.3.0_kernel-bundle.zip`，`48346672` 字节，`sha256:d0fb2162…`）仅作对照，不纳入本仓库锁定；本仓库只锁定上述 APK 与源码提交。

## 6. 本地验证

1. `git apply --check` / `git apply`：SUSFS 候选补丁（SHA-256 `d36aacc1…7691c` 不变）应用到 FinaSU v2.3.0 + 目标内核树，rc 0，无冲突。
2. FinaSU v2.3.0 `kernel/setup.sh --dir` + 仓库 `scripts/integrate_finasu.sh`：rc 0，输出 `[ok] FinaSU v2.3.0 Built-In source integration prepared (not compiled)`；`drivers/kernelsu` 符号链接、`drivers/Makefile`、`drivers/Kconfig` 均存在。
3. 仓库 `scripts/apply_susfs.sh`：`[ok] SUSFS candidate applied` + `SUSFS Inline: direct entry-point check passed`，rc 0。
4. FinaSU v2.3.0 `scripts/tests/test_dynamic_compat.py`：`Ran 1 test ... OK`。
5. FinaSU v2.3.0 `scripts/tests/test_package_events.py`：运行通过（rc 0）。
6. FinaSU v2.3.0 `scripts/tests/preinit_uapi.c`：宿主 gcc 编译通过，`KERNEL_SU_UAPI_VERSION != 7` 等断言运行 rc 0。
7. 仓库脚本语法：全部 `scripts/*.sh` `bash -n` rc 0；`locks/sources.json` JSON 合法。
8. 打包模拟：`ENABLE_KPM=false` 生成 `...-v2.3.0-SUSFS-v2.4.0-unknown.zip` + `.sha256`，`ENABLE_KPM=true`（mock proof）生成 `...-v2.3.0-SUSFS-v2.4.0-unknown-KPM.zip` + `.sha256`，`kernel.string` 追加 ` + KPM`。
9. 限制：本地为 Android aarch64 环境，无锁定 Clang r450784e / pahole，不做真实内核编译；真实编译、链接、KernelPatch 下载注入与产物验证由 GitHub Actions 完成。KPM=true 真实路径未在本轮本地重跑（需外网下载锁定资产），沿用 v2.2.3 CI 修复后的锁与脚本。

## 7. 待 GitHub Actions 与真机验证

1. 手动触发 `Kernel Build`，`enable_kpm=false`：确认 FinaSU 集成、SUSFS + Inline、合并配置、ThinLTO 编译 Image/dtbs、AnyKernel3 打包（`...-v2.3.0-SUSFS-v2.4.0-<sha>.zip` + `.sha256`）全部成功。
2. 如需 KPM：手动触发 `enable_kpm=true`，确认 `kpimg-linux`（`e3277219…7e1c`）与 `kptools-linux`（`4964fe04…3b64e2`）通过锁定 SHA-256，生成 `kpm-proof.json` 与 `...-KPM.zip`。
3. 真机：备份 boot 后 `fastboot boot` 临时引导验证开机、FinaSU 授权、SUSFS 功能、SELinux 规则更新后 `/sys/fs/selinux/policy` 可读取；管理器覆盖安装 `FinaSU_v2.3.0_33493-release.apk`。
4. 不混用旧 ksud / 旧管理器与 v2.3.0 驱动；管理器与内嵌 ksud 随 APK 一并更新。
