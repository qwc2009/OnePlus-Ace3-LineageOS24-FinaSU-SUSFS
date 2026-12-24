# FinaSU v2.0.6 → v2.1.1 升级记录

## 锁定信息

- 原锁定：FinaSU `v2.0.6` / `2021267c6a532ebe46354cfeb6211baf15919d13`
- 新锁定：FinaSU `v2.1.1` / `19ab34b16668c09dc62a544b1d6f500712c61807`
- 官方 Release：`https://github.com/LyraVoid/FinaSU/releases/tag/v2.1.1`（发布时间 `2026-12-21T14:40:21Z`）
- 上游 tag：annotated tag 对象 `96a3c359286625ae19de59c8ef987c53fd6f7a14` 指向提交 `19ab34b16668c09dc62a544b1d6f500712c61807`
- 官方 Release 正文性质：紧急更新。修复提交为 `19ab34b16668c09dc62a544b1d6f500712c61807`（`uapi: Restore upstream fastbootd and UID policy ioctl numbers`）

## 1. 文件级改动审查（v2.0.6 → v2.1.1）

比对方式：官方源码 tarball 本地逐文件比对（`v2.0.6` 与 `v2.1.1` 解包树），并以 GitHub compare API 交叉核对（ahead 14 / behind 0，14 个提交，约 127 个文件）。

本地逐文件结果：修改 118 个文件、新增 7 个、删除 2 个。

| 范围 | 变化 |
| --- | --- |
| `uapi/supercall.h` | +5/−3：3 个 ioctl 编号由 `34/35/36` 恢复为 `23/24/25`；`KERNEL_SU_UAPI_VERSION` 仍为 `7`，未变；`KSU_IOCTL_DYNAMIC_MANAGER_COMPAT`(37)、`KSU_IOCTL_GET_FULL_VERSION_COMPAT`(100) 保留 |
| `kernel/**` | 零变化：`Kbuild`、`Kconfig`、`setup.sh`、`extension/susfs.c`、`supercall/dispatch.c`、`policy/uid_policy.c`、`manager/dynamic_manager.c` 等均无改动。`kernel/include/uapi` 是指向 `../../uapi` 的符号链接，因此新编号经头文件自动生效 |
| `uapi/app_profile.h`、`uapi/netisolate.h`、`uapi/uts_view.h` | 零变化 |
| `scripts/tests/preinit_uapi.c` | 更新断言：`KERNEL_SU_UAPI_VERSION=7`，并新增 6 个 ioctl 数值断言 |
| `scripts/tests/test_dynamic_compat.py` | 无变化 |
| `manager/` | COUI 17.0.2-alpha2、M3E 弹窗统一、主题预览、应用图标/多语言等 UI 改动，不影响本仓库构建路径 |
| `userspace/folkzygisk` | 同步 ReZygisk，不影响本仓库构建路径（本仓库不构建 folkzygisk） |
| `userspace/nomount` | 升级至 v2.4.0，不影响本仓库构建路径（仅 LKM 场景） |
| `userspace/ksud/src/boot_patch.rs`、`nomount*` | GKI 版本检查等修复；本仓库不构建 ksud，ksud 由管理器 APK 内置 |
| `website/`、`logo.png` | 文档与资源，无功能影响 |

14 个上游提交中的关键条目：`19ab34b1` uapi 编号修复、`041344ea` nomount v2.4.0、`4a9b5d6a` folkzygisk 同步、`aa9cc6fb` ksud GKI 版本检查修复、`b9667311` COUI 更新及后续 manager UI 提交、`e8150781` 站点文档刷新。

## 2. UAPI / ioctl 变化

| 接口 | v2.0.6 编号 | v2.1.1 编号 | v2.1.1 cmd 值 |
| --- | --- | --- | --- |
| `KSU_IOCTL_CHECK_FASTBOOTD` | 34 | **23** | `0x80004b17` |
| `KSU_IOCTL_GET_UID_POLICY_SNAPSHOT` | 35 | **24** | `0xc0204b18` |
| `KSU_IOCTL_GET_UID_POLICY_EVENT_FD` | 36 | **25** | `0x40104b19` |
| `KSU_IOCTL_DYNAMIC_MANAGER_COMPAT` | 37 | 37 | `0xc1a04b25` |
| `KSU_IOCTL_GET_FULL_VERSION_COMPAT` | 100 | 100 | `0x80004b64` |
| `KSU_IOCTL_GET_DYNAMIC_MANAGERS` | 23 | 23 | `0xc0104b17` |
| `KSU_IOCTL_SET_DYNAMIC_MANAGER_GRANTS` | 24 | 24 | `0x40004b18` |
| `KSU_IOCTL_GET_UTS_VIEW_CONFIG` | 25 | 25 | `0xc3cc4b19` |
| `KERNEL_SU_UAPI_VERSION` | 7 | 7 | — |

说明：

- 23/24/25 与 FinaSU 既有扩展（`GET_DYNAMIC_MANAGERS=23`、`SET_DYNAMIC_MANAGER_GRANTS=24`、`GET_UTS_VIEW_CONFIG=25`）同编号但方向或结构体大小不同，完整 32 位 ioctl cmd 互不相等（已由 `scripts/tests/preinit_uapi.c` 断言与宿主编译运行验证），不冲突。
- v2.1.1 `uapi/supercall.h` 中不再存在编号 34/35/36 的接口。
- 结构体布局与 ABI 无变化，仅 3 个 ioctl cmd 数值变化；驱动侧 `supercall/dispatch.c` 未改，随 `uapi/supercall.h` 自动切换。
- **不兼容说明**：`uapi_version` 仍为 7，无法仅凭该字段区分新旧管理器；旧版管理器（33434）对新驱动调用 34/35/36 将返回 `ENOTTY`，UID 策略快照、变更通知与 fastbootd 救援功能失效。

## 3. 管理器 APK 与签名

| 项 | v2.0.6 | v2.1.1 |
| --- | --- | --- |
| APK | `FinaSU_v2.0.6_33434-release.apk` | `FinaSU_v2.1.1_33448-release.apk` |
| size | `31034481` | `31050865` |
| SHA-256 | `7bdb0440d9b8cb01b915adc225c6eee0cf3f6d14545f090ac804bd2b4a2c8dad` | `1a0df85ebddd94c90f4d610975e502913244cb980d0d2eb7d25c27282db29e96` |
| 签名证书 v2 DER 长度 | `0x2cc` | `0x2cc` |
| 签名证书 SHA-256 | `2d89b50aaf1db013c2b6738f973f48b62ea21a3a8d7216bfec3521065d448458` | 同左（完全一致） |

- 证书与 v2.0.6 完全一致，`config/manager-signature.env` 的 `KSU_EXPECTED_SIZE=0x2cc`、`KSU_EXPECTED_HASH=2d89b50aaf…` 保持不变。
- 覆盖安装新 APK 时签名一致、数据保留；首页应显示 `33448-7`。
- 内嵌 ksud 为 2.1.1；官方要求管理器、ksud 与驱动成对更新，不得混用旧 ksud 与新驱动。本仓库不构建 ksud，ksud 由管理器 APK 内置提供。

## 4. 配置与依赖变化

- `kernel/Kconfig`、`kernel/Kbuild` 零变化：`config/finasu-builtin.config`、`config/thinlto.config` 无需改动；5.15 适配无新增依赖。
- `config/manager-signature.env` 无需改动（签名证书一致）。
- SUSFS：`kernel/extension/susfs.c` 与 SUSFS 补丁涉及文件零交集；SUSFS v2.4.0 Inline 保持。
- KPM：`kernel/extension/` 仍只有 `susfs.c`，`kernel/Kconfig` 仍无 `config KPM` → 现有 KernelPatch `kptools -p` 后处理注入路线不变。

## 5. 验证结果（本地静态与集成准备层）

验证基准：干净 Linux 5.15.227 树，锁定提交 `b12f70fa997a3b9081df8ed64751a3f73ed58bb4`（并已在先前锁定 `5d280e265c5e2f65ada832b386952b5f38d02c92` 上复验），临时 worktree 中执行，不修改项目仓库与分支。

1. `sh kernel/setup.sh --dir <FinaSU v2.1.1>`：成功，`drivers/kernelsu` 符号链接、`drivers/Makefile`、`drivers/Kconfig` 集成正常。
2. `git apply --check` / `git apply` 仓库 `patches/susfs/50_add_susfs_android13-5.15_astonc.patch`：成功。
3. `drivers/kernelsu/tools/check_susfs_inline.sh <kernel>`：PASS（`SUSFS Inline: direct entry-point check passed`）。
4. FinaSU v2.1.1 自带 `scripts/tests/test_dynamic_compat.py`：`Ran 1 test ... OK`。
5. FinaSU v2.1.1 自带 `scripts/tests/preinit_uapi.c`：宿主 gcc 编译通过，运行返回 0（ioctl 编号与结构体布局断言全部成立）。
6. `locks/sources.json` JSON 解析通过；修改脚本 `bash -n` 语法检查通过。
7. AnyKernel3 打包脚本模拟（假 Image + 模拟 AnyKernel3 目录）：生成 `OnePlus-Ace3-astonc-LineageOS24-FinaSU-v2.1.1-SUSFS-v2.4.0-<sha>.zip` 与同名 `.sha256`（开启 KPM 时为 `-KPM.zip`），`kernel.string` 版本正确。

**验证边界**：本地环境无锁定 Clang `r450784e`、无 `ld.lld`、无 `pahole`，以上不等同于真实 GitHub Actions 编译、链接、AnyKernel3 真机刷入与运行验证。

## 6. 升级与刷入配套要求

1. 新内核（含 `19ab34b16668c09dc62a544b1d6f500712c61807` 修复）必须与 `FinaSU_v2.1.1_33448-release.apk` 成对使用；不要只刷内核而保留旧管理器，也不要用旧内核配新管理器。
2. 刷入 AnyKernel3 ZIP 后，安装/覆盖升级 `FinaSU_v2.1.1_33448-release.apk`；确认首页显示 `33448-7`。
3. 若设备上存在旧 ksud 残留文件，随新 APK 一并更新，禁止新旧 ksud 与驱动混用。
4. 刷入前备份 boot 分区；刷入后首次开机验证 Root、SUSFS、KPM（如启用）。

## 7. 尚未解决的问题

- 真实 GitHub Actions 构建（Image、DTB、AnyKernel3 ZIP）尚未在本轮执行，需维护者手动触发 `workflow_dispatch`。
- 内核锁定已更新为 `b12f70fa997a3b9081df8ed64751a3f73ed58bb4`（详见 `docs/KERNEL_UPGRADE_b12f70fa.md`）。
- 真机启动、FinaSU Root、SUSFS 与 KPM 功能尚未验证。
