# FinaSU v2.0.5 → v2.0.6 升级记录

- 原锁定：FinaSU `v2.0.5` / `e8e7fd493ffdc6d4e6823031458e7d1aaca41acb`
- 新锁定：FinaSU `v2.0.6` / `2021267c6a532ebe46354cfeb6211baf15919d13`
- 官方 Release：`https://github.com/LyraVoid/FinaSU/releases/tag/v2.0.6`（发布时间 `2026-12-16T16:23:42Z`）
- 内核锁定不变：Linux 5.15.227 / `5d280e265c5e2f65ada832b386952b5f38d02c92`；SUSFS、AnyKernel3、Clang r450784e 均不变

## 1. 文件级改动审查（v2.0.5 → v2.0.6）

对 FinaSU 源码树全量比对（排除 `website/`、`manager/`、`userspace/`、`.github/`），内核与脚本侧变更仅以下 12 项：

| 文件 | 变化 |
| --- | --- |
| `kernel/hook/setuid_hook.c` | +4/-4，改用 `ksu_mark_task(t, true)` / `ksu_unmark_current()` |
| `kernel/hook/syscall_event_bridge.c` | +1/-1，改用 `ksu_unmark_current()` |
| `kernel/hook/syscall_hook_manager.c` | +193/-101，重写 tracepoint 监听者跟踪逻辑 |
| `kernel/hook/tp_marker.c` | +58/-64，独立 TIF 标记 + only-listener 模式 |
| `kernel/hook/tp_marker.h` | +11/-30，新增 `TIF_KSU_SYSCALL_TRACEPOINT_REDIRECT=62` |
| `kernel/manager/dynamic_manager.c` | +116/-19，动态管理器 compat/revision/package/prune |
| `kernel/manager/dynamic_manager.h` | +4/-3，新增 `prune`、`compat`、`version` 接口 |
| `kernel/manager/throne_tracker.c` | +4/-1，调用新 `note_scanned(uid, pkg, match)` 与 `prune()` |
| `kernel/policy/app_profile.c` | +4/-2，改用 `ksu_mark_task(t, true)` 并加 `rcu_read_lock()` |
| `kernel/supercall/dispatch.c` | +60/-19，新增两个 ioctl handler 与版本上报 |
| `uapi/supercall.h` | +18/-0，新增 compat 结构体与两个 ioctl 定义 |
| `scripts/tests/test_dynamic_compat.py` | 新增，Python 单测（v2.0.6 自带） |

`kernel/setup.sh`、`kernel/Kbuild`、`kernel/Kconfig` 无变化。

## 2. 重点审查结论

### 2.1 `KSU_IOCTL_DYNAMIC_MANAGER_COMPAT`
- 定义于 `uapi/supercall.h`：`_IOWR('K', 37, struct ksu_dynamic_manager_compat_cmd)`。
- 另新增 `KSU_IOCTL_GET_FULL_VERSION_COMPAT = _IOC(_IOC_READ, 'K', 100, 0)`。
- 编号 37 与 100 在 FinaSU v2.0.6 已用 ioctl 编号中无冲突（现有 1–36 与 22/23/24 等）。
- 注册于 `kernel/supercall/dispatch.c`：`DYNAMIC_MANAGER_COMPAT` 仅 root 可调（`only_root`），`GET_FULL_VERSION_COMPAT` 为 `always_allow`；两者均包在 `#ifdef CONFIG_KSU_DYNAMIC_MANAGER` 内。

### 2.2 `dynamic_manager.c` / `dynamic_manager.h`
- `dynamic_manager_app` 增加 `u64 revision`、`char package[KSU_MAX_PACKAGE_NAME]`、`struct ksu_dynamic_manager_compat compat`，移除 `u32 version_code`。
- 新接口：`ksu_dynamic_manager_prune()`、`ksu_dynamic_manager_compat()`、`ksu_dynamic_manager_version(uid, out)`；`note_scanned()` 签名增加 `package` 参数。
- `valid_version_string()` 校验 `version_full` 为合法 UTF-8 且无 CR/LF；写入使用 revision + hash + package 三重比对，不匹配返回 `-ESTALE`。
- 这些接口均为新符号，v2.0.6 树内引用完整（旧符号在 v2.0.6 中已 0 残留）。

### 2.3 `syscall_hook_manager.c` / `tp_marker.c` / `tp_marker.h`
- 旧的 `syscall_regfunc` / `syscall_unregfunc` kretprobe 方案改为对 `tracepoint_add_func`（或回退 `tracepoint_probe_register_prio_may_exist` / `tracepoint_probe_register_prio`）与 `tracepoint_probe_unregister` 下 kretprobe，用于跟踪 sys_enter/sys_exit tracepoint 监听者数量。
- 新增 `TIF_KSU_SYSCALL_TRACEPOINT_REDIRECT=62` 作为 KSU 私有任务标记，与 5.15 arm64 既有 TIF（最高常规位 26）、FinaSU 自身 `TIF_KSU_DISABLE_ESCAPE_WITH_ROOT=63`、SUSFS `TIF_PROC_UMOUNTED=33` / `TIF_PROC_NO_SU=34` / `TIF_PROC_UMOUNTED_FOR_ZYGOTE_NEXT=35` 无冲突。
- 5.15 符号可得性：`kernel/tracepoint.c` 存在并导出 `tracepoint_probe_register_prio_may_exist`、`tracepoint_probe_register_prio`、`tracepoint_probe_unregister`；`tracepoint_add_func` 为非导出内部函数，由 `find_kernel_symbol_exact()` 查询，若被 LTO 内联或不可得则按上游设计走 `shared` 回退（保持 syscall tracing 对所有任务开启），不会编译失败。
- 依赖配置：`CONFIG_KRETPROBES=y`、`CONFIG_TRACEPOINTS=y`、`CONFIG_HAVE_SYSCALL_TRACEPOINTS=y` 已在现有 5.15.227 合并配置中存在。
- 依赖符号：`ksu_mark_task`、`ksu_unmark_current`、`ksu_set_only_listener_locked`、`find_kernel_symbol_exact` 在 v2.0.6 树内定义齐全；SUSFS 补丁不含被移除的旧符号引用。

### 2.4 `syscall_event_bridge.c` / `setuid_hook.c` / `app_profile.c`
- 仅函数调用替换为新 API；`app_profile.c` 额外加 `rcu_read_lock()/rcu_read_unlock()` 包裹 `for_each_thread`。
- 与 SUSFS Inline 的 `ksu_sucompat_mark_no_su()` 调用点保留不变。

### 2.5 `supercall/dispatch.c` / `uapi/supercall.h`
- 版本上报：`ksu_get_version` / 兼容版本接口在 `CONFIG_KSU_DYNAMIC_MANAGER` 下用 compat 的 `version`、`uapi_version` 覆盖默认值；`ksu_get_full_version` 改为可变长拷贝（255 字节缓冲）。
- 新增 ioctl 编号 37、100 见 2.1。

## 3. UAPI 变化

新增结构：

```c
struct ksu_dynamic_manager_compat {
    __u32 apk_version;
    __u32 version;
    __u32 uapi_version;
    char version_full[64];
};

struct ksu_dynamic_manager_compat_cmd {
    __u32 appid;
    __u32 write;
    __aligned_u64 revision;
    char package[KSU_MAX_PACKAGE_NAME];
    char hash[65];
    struct ksu_dynamic_manager_compat compat;
};
```

新增 ioctl：`KSU_IOCTL_DYNAMIC_MANAGER_COMPAT`（编号 37，`_IOWR`）、`KSU_IOCTL_GET_FULL_VERSION_COMPAT`（编号 100，`_IOC(_IOC_READ,...,0)`）。

## 4. 配置变化

- FinaSU `Kconfig` 无变化，无新增配置符号。
- `CONFIG_KSU_DYNAMIC_MANAGER` 在 v2.0.5/v2.0.6 均为 `default y`（`depends on KSU && !KSU_DISABLE_MANAGER`），现有合并配置中已为 `CONFIG_KSU_DYNAMIC_MANAGER=y`，无需修改 `config/finasu-builtin.config`。
- `config/thinlto.config`、`merge_kernel_config.sh` 强制项均无需修改。

## 5. 集成与兼容验证（本地静态）

在干净的 Linux 5.15.227 树（`5d280e265c5e2f65ada832b386952b5f38d02c92`）上执行：

1. `sh kernel/setup.sh --dir <FinaSU v2.0.6>`：成功，`drivers/kernelsu` 符号链接、`drivers/Makefile`、`drivers/Kconfig` 集成正常。
2. `git apply --check` + `git apply` SUSFS 候选补丁（SHA-256 未变）：成功。
3. `kernel/tools/check_susfs_inline.sh`：`SUSFS Inline: direct entry-point check passed`。
4. v2.0.6 自带 `scripts/tests/test_dynamic_compat.py`：`Ran 1 test ... OK`。
5. 全树旧符号残留检索：`ksu_set_task_tracepoint_flag`、`ksu_clear_task_tracepoint_flag*`、`ksu_mark_running_process_locked`、`ksu_dynamic_manager_version_code`、`ksu_tp_marker_reg_count/inc/dec` 在 v2.0.6 与 SUSFS 补丁中均为 0 处引用。

## 6. 管理器 APK 签名

- 新 APK：`FinaSU_v2.0.6_33434-release.apk`，size `31034481`，SHA-256 `7bdb0440d9b8cb01b915adc225c6eee0cf3f6d14545f090ac804bd2b4a2c8dad`。
- APK Signing Block v2 证书 DER：长度 `0x2cc`（716 字节），SHA-256 `2d89b50aaf1db013c2b6738f973f48b62ea21a3a8d7216bfec3521065d448458`。
- 与 v2.0.5 证书完全一致 → `config/manager-signature.env` 保留 `KSU_EXPECTED_SIZE=0x2cc`、`KSU_EXPECTED_HASH=2d89b50aaf…`，未修改。

## 7. 保留项

- SUSFS v2.4.0 Inline 补丁与 SHA-256 校验
- ThinLTO 配置与 `check_lto_config.sh`
- AnyKernel3 打包流程（命名版本更新为 `FinaSU-v2.0.6`）
- KernelPatch 0.14.0 KPM 可选集成（`enable_kpm`、`apply_kpm.sh`、`verify_kpm.sh`、`scripts/package_anykernel3.sh` 的 `-KPM` 命名）
- 设备配置、Clang r450784e、JOBS、Workflow 架构

## 8. 未验证 / 未解决

- 未在本地执行交叉编译（环境无 Clang 工具链与 aarch64 交叉编译器），完整 `make Image` 与 `vmlinux` 链接由维护者在 CI 手动触发验证。
- 未在真机验证开机、Root、SUSFS、Dynamic Manager、KPM 行为。
- `tracepoint_add_func` 在 ThinLTO 下是否被内联、是否需要走 `shared` 回退，需在真实 CI 编译产物 `System.map`/`vmlinux` 中核实。
- `scripts/tests/test_dynamic_compat.py` 仅验证 UAPI 布局/偏移，不等于内核编译验证。
