# KPM 集成（可选，KernelPatch）

本文件记录在 FinaSU v2.3.0 Built-In + SUSFS v2.4.0 Inline 内核项目上增加可选 KPM 支持时的源码兼容性审查结论与实现方式（首次审查基于 v2.0.5，已在 v2.0.6、v2.1.1、v2.2.3 与 v2.3.0 上复核：`extension/` 仍无 KPM 框架，`Kconfig` 仍无 `CONFIG_KPM`，结论与实现不变）。

## 1. 源码兼容性审查结论

审查对象：

- 参考实现：旧 SukiSU-Nova `kernel/extension/` KPM 子系统（`extension/kpm.c`、`extension/kpm/kpm.c`、`bridge.h`、`compact.c`、`super_access.c`）
- 目标内核：FinaSU v2.3.0（commit `34e9932bf49b947e40475aea4b28d512b0a89777`；前版 v2.2.3 `b044a4626e2877296747018138ed328c0006a7fa`、v2.1.1 `19ab34b16668c09dc62a544b1d6f500712c61807`、v2.0.6 `2021267c6a532ebe46354cfeb6211baf15919d13`，初版审查为 v2.0.5 `e8e7fd493ffdc6d4e6823031458e7d1aaca41acb`）

结论：

1. 旧 SukiSU 的 KPM 代码依赖其 `extension` 扩展注册框架：`KSU_IOCTL_EXTENSION`、`ksu_extension_id`、`ksu_register_extension_handler`、`extension/kpm.c` 等。FinaSU v2.3.0 的 `kernel/extension/` 下只有 `susfs.c`，没有 extension 注册表、没有 `KSU_IOCTL_EXTENSION`、也没有相应 uapi 头。旧补丁无法等价 `git apply` 到 FinaSU。
2. FinaSU v2.3.0 的 `kernel/Kconfig` 中不存在 `config KPM`。对该树强制写 `CONFIG_KPM=y` 会在 `olddefconfig` 时被当作未知符号丢弃，不产生任何内核实现。因此本项目不设置 `CONFIG_KPM`，也不新增伪造的 Kconfig 开关。
3. KernelPatch 的 KPM 加载器并不在内核源码树里，而是独立的 freestanding 镜像 `kpimg`，通过 `kptools -p -i Image -k kpimg` 静态注入最终 `Image`（替换内核启动入口并附加 kpimg 与预设信息）。因此“仅设置 `CONFIG_KPM=y`”确实不构成集成。
4. FinaSU v2.3.0 的 `kernel/Kbuild` 新增要求：`CONFIG_KSU=y` 时 `CONFIG_KSU_HOOK_TRACEPOINT` 与 `CONFIG_KSU_HOOK_SUSFS_INLINE` 至少启用一个（否则 Kbuild 报错）。本项目启用 `CONFIG_KSU_HOOK_SUSFS_INLINE=y`，满足该要求。
4. KernelPatch 的公开要求是内核配置 `CONFIG_KALLSYMS=y`。本项目 `merge_kernel_config.sh` 强制 `CONFIG_KALLSYMS_ALL=y`（FinaSU Kbuild 亦强制），`CONFIG_KSU=y`、`CONFIG_KPROBES=y` 已存在，满足要求。

## 2. 实现方式

KPM 开启时：

- 使用锁定的 KernelPatch release 资产，SHA-256 校验后执行 `kptools -p -i Image -k kpimg -s <superkey> -o Image.kpm-tmp`；
- 校验 `kptools -l -i Image.kpm-tmp` 输出 `patched=true` 后，原 `Image` 备份为 `Image.pre-kpm`，打完补丁的镜像替换到 `Image`；
- 生成 `work/artifacts/kpm-proof.json`，记录 KernelPatch tag/commit、kptools 与 kpimg 的 SHA-256、kpimg 版本号、补丁前后 Image SHA-256。superkey 不写入 proof、不打印到日志。

KPM 关闭时（完全跳过，不接触 KernelPatch）：
- `apply_kpm.sh`：不读取 `kernelpatch.*` 锁定字段，不创建 KernelPatch 工具目录，不下载 kptools/kpimg，不做任何 SHA-256 校验，不调用 `kptools`，不改动 `Image`；仅清理旧 KPM 产物并写入跳过记录 `work/artifacts/kpm-disabled.json`（含当时 `Image` 的 SHA-256）。
- `kernel-build.yml`：`Apply optional KernelPatch KPM integration` 步骤带 `if: ${{ inputs.enable_kpm == true }}`，普通构建直接跳过该步骤；随后 `verify_kpm.sh` 仍执行，以轻量方式校验“未启用 KPM 状态”。
- `verify_kpm.sh`：不要求 KernelPatch 工具存在；检查无 KPM proof / superkey / patch-info / `Image.pre-kpm` / `Image.kpm-tmp` 残留、跳过记录（若存在）与当前 `Image` SHA-256 一致、`.config` 不含 `CONFIG_KPM=`；若本地恰有已存在的 kptools，则额外确认 `patched=false`。

### 锁定的 KernelPatch 资产

| 项 | 值 |
| --- | --- |
| 仓库 | `https://github.com/bmax121/KernelPatch` |
| tag | `0.14.0` |
| commit | `48c21d793958d9f026c85ef815283718fc5cacdd` |
| `kptools-linux` | `4964fe04a3e97da486417c408af7c7a2a789e7ce873d8dde9a6b9ce3ff3b64e2` |
| `kpimg-linux` | `e3277219752f08223c8190d1a010b285425c739526004b67e170472d753d7e1c`（367472 字节） |

> 资产重传说明（2026-12-31 核实）：上游 `bmax121/KernelPatch` 在 tag `0.14.0` 未变的情况下于 `2026-12-19T13:08:21Z` 重新上传了 `kpimg-linux`（同时 `kpimg-android` 等资产也更新，`kptools-linux` 未变）。旧锁定值 `5e466a95…71d0f33`（299120 字节）已不再由 Release 提供，CI 实测下载得到 `e3277219…753d7e1c`（367472 字节），与 GitHub Release API 的资产 digest 一致。锁定已同步为上游当前资产 digest，并在 `locks/sources.json` 保留 `previous_sha256` / `asset_updated_at` / `note` 审计字段；SHA-256 校验逻辑未削弱。

选用 `kpimg-linux`（非 `ANDROID=1` 的 `kpimg-android`），以去掉 KernelPatch 自带 sucompat / Android sepolicy 相关补丁，减少与 FinaSU Built-In 的叠加覆盖面。

### 校验门禁

`scripts/verify_kpm.sh`：

- `ENABLE_KPM=true`：强制 `CONFIG_KSU=y`、`CONFIG_KPROBES=y`、`CONFIG_KALLSYMS=y`、`CONFIG_KALLSYMS_ALL=y`；校验 kptools/kpimg 的锁定 SHA-256；Image `patched=true`；proof 存在且 Image/kpimg SHA-256 一致。
- `ENABLE_KPM=false`：不要求 KernelPatch 工具；无 KPM proof / superkey / patch-info 残留；无 `Image.pre-kpm` / `Image.kpm-tmp`；跳过记录（若存在）中的 Image SHA-256 与当前一致；`.config` 不含 `CONFIG_KPM=`。
- 任一失败 `exit 1` 终止构建。

### Workflow 输入

`kernel-build.yml` 的 `workflow_dispatch` 新增：

- `enable_kpm`（boolean，默认 `false`）
- `kpm_superkey`（string，默认空；为空时由 `openssl rand -hex 16` 生成随机 superkey，写入产物 `kpm-superkey.txt`，不打印）

### 打包命名

- 普通构建：`OnePlus-Ace3-astonc-LineageOS24-FinaSU-v2.3.0-SUSFS-v2.4.0-<sha>.zip`（版本随 FinaSU 锁定更新）
- KPM 构建：同上，追加 `-KPM`；`.sha256` 文件名与 zip 同名；`anykernel.sh` 的 `kernel.string` 追加 ` + KPM`

## 3. 产物

- `work/artifacts/OnePlus-Ace3-...-<sha>[-KPM].zip`
- 同名 `.sha256`
- `work/artifacts/kpm-proof.json`（KPM 开启时）
- `work/artifacts/kpm-superkey.txt`（仅随机生成 superkey 时）
- `work/artifacts/kpm-patch-info.txt`（KPM 开启时）
- `work/artifacts/kpm-disabled.json`（KPM 关闭时由 `apply_kpm.sh` 写入的跳过记录）

## 4. 使用与风险说明

- KPM 的加载与卸载通过 KernelPatch 用户态工具（`kpatch` / `kp`，需与 kpimg 同版本）使用上表 superkey 调用 SuperCall；本项目不产出该用户态工具。
- FinaSU 官方文档警告：FinaSU Built-In 与 KernelPatch 两套补丁同时存在时，冲突比 LKM 更难排查，也可能直接导致无法开机。KPM 构建应先在已备份 boot 分区的前提下用 `fastboot boot` 临时引导验证，确认可开机再刷入。
- KPM 产物尚未经过真机启动验证；验证状态以仓库 `README.md` 为准。
