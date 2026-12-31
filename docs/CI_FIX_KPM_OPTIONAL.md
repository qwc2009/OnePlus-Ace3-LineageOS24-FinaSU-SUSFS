# CI 修复记录：普通构建跳过可选 KernelPatch KPM（2026-12-31）

## 1. 失败记录

- 仓库：`qwc2009/OnePlus-Ace3-LineageOS24-FinaSU-SUSFS`
- 分支 / 提交：`finasu-v2.2.3` @ `d2f7616714`（对应 FinaSU v2.2.3 Built-In + SUSFS v2.4.0 Inline）
- Actions：run `52947929248`，job `163930085134`，结论 `failure`
- 失败步骤：Step 10 `Apply optional KernelPatch KPM integration`
- 报错：`sha256 mismatch for .../kpimg-linux: got e3277219…753d7e1c want 5e466a95…71d0f33`
- Step 1–9（Fetch 源码、Clang、FinaSU 集成、SUSFS + Inline 检查、pahole、编译 Image/dtbs）全部 success；Step 11 `Verify KPM integration state` 与 Step 12 `Package AnyKernel3` 被 skipped。

## 2. 根因

1. `scripts/apply_kpm.sh`：`fetch_asset` 下载 kptools/kpimg、`chmod`、`kptools -v -k` 位于 `ENABLE_KPM=true` 分支之外，`ENABLE_KPM=false` 时仍无条件下载并做 SHA-256 校验，`else` 分支还依赖 kptools 执行 `kptools -l`。
2. `.github/workflows/kernel-build.yml`：`Apply optional KernelPatch KPM integration` 步骤没有 `if:` 条件，普通构建也会运行该脚本。
3. `scripts/verify_kpm.sh`：无条件要求 kptools/kpimg 存在、比对 SHA-256、执行 `kptools -l`，`ENABLE_KPM=false` 分支也依赖 KernelPatch 工具。
4. 触发条件：上游 `bmax121/KernelPatch` 在 tag `0.14.0` 未变的情况下，于 `2026-12-19T13:08:21Z` 重新上传了 Release 资产；`kpimg-linux` 从 299120 字节 / `5e466a95…71d0f33` 变为 367472 字节 / `e3277219…753d7e1c`（`kptools-linux` 未变，仍为 1721648 字节 / `4964fe04…3b64e2`）。CI 实测值与 GitHub Release API 的资产 digest 一致，旧锁定值对应的文件已不再提供。
5. `scripts/package_anykernel3.sh` 另外存在一处潜在问题：`set -o pipefail` 下 `unzip -Z1 "$zip_path" | grep -Fxq "$entry"` 在匹配成功后 grep 提前退出，可能触发 unzip SIGPIPE（141）导致误报 “packaged zip missing ...”。本次一并修复。

## 3. 修复内容

| 文件 | 修改 |
| --- | --- |
| `scripts/apply_kpm.sh` | `ENABLE_KPM=false` 在读取任何 `kernelpatch.*` 锁定字段之前直接 `exit 0`：不创建工具目录、不下载、不做 SHA-256 校验、不调用 kptools、不改动 `Image`；清理旧 KPM 产物并写入 `work/artifacts/kpm-disabled.json`（含当前 Image SHA-256）。`ENABLE_KPM=true` 路径保持完整锁定 SHA-256 校验、`kptools -p` 注入、`patched=true` 检查、`Image.pre-kpm` 备份、`kpm-proof.json` 生成；sha256 失败报错附带下载 URL。 |
| `scripts/verify_kpm.sh` | 锁定字段读取、工具存在检查、两个 SHA-256 比对、`kptools -l` 全部移入 `ENABLE_KPM=true` 分支；true 分支保留 `CONFIG_KSU/KPROBES/KALLSYMS/KALLSYMS_ALL=y`、`patched=true`、proof 与 Image/kpimg SHA 一致性校验。`ENABLE_KPM=false` 分支不要求工具：检查无 proof/superkey/patch-info/`Image.pre-kpm`/`Image.kpm-tmp` 残留、跳过记录（若存在）与当前 Image SHA-256 一致、`.config` 不含 `CONFIG_KPM=`；若本地恰有已存在 kptools，则额外校验 `patched=false`。 |
| `.github/workflows/kernel-build.yml` | job 级 `ENABLE_KPM: ${{ inputs.enable_kpm == true }}`；`Apply optional KernelPatch KPM integration` 增加 `if: ${{ inputs.enable_kpm == true }}`；`Verify KPM integration state` 保持无条件执行并显式传入同样的 `ENABLE_KPM`；artifact 上传清单增加 `work/artifacts/kpm-disabled.json`。 |
| `scripts/package_anykernel3.sh` | 先一次性读取 `unzip -Z1` 条目列表再 `grep -Fxq`，消除 pipefail + SIGPIPE 误报；普通构建与 `-KPM` 构建命名、`kernel.string` 追加 ` + KPM`、proof 一致性校验逻辑不变。 |
| `locks/sources.json` | `kernelpatch.kpimg_linux` 的 `size`/`sha256` 同步为上游当前资产 `367472` / `e3277219…753d7e1c`，并新增审计字段 `previous_sha256`、`asset_updated_at`、`note`。锁定校验逻辑未删除、未弱化。 |
| `docs/KPM.md`、`README.md` | 同步 KPM 关闭路径的完全跳过语义、资产表与新 digest 及上游重传说明、校验门禁与产物列表。 |

未改动：FinaSU v2.2.3 Built-In 集成逻辑、SUSFS Inline、ThinLTO、Kernel 配置、打包命名、历史升级文档、历史提交与 tag。

## 4. 本地验证（静态 + 脚本级 + 打包模拟）

环境：Android 上的 Ubuntu 终端（aarch64），无锁定 Clang/pahole，无法运行 x86-64 Linux `kptools-linux` 真实二进制，因此 KPM 开启路径用 mock kptools 做脚本逻辑验证；真实注入与编译验证由 GitHub Actions 完成。

1. 语法：`bash -n` 通过（`apply_kpm.sh`、`verify_kpm.sh`、`package_anykernel3.sh`）；`locks/sources.json` 为合法 JSON。
2. `ENABLE_KPM=false` 正常路径：`apply_kpm.sh` rc=0，仅生成 `artifacts/kpm-disabled.json`，未创建 `toolchain/` 目录、无下载；`verify_kpm.sh` rc=0。
3. `ENABLE_KPM=false` + workflow 条件跳过（无 `kpm-disabled.json`）：`verify_kpm.sh` rc=0。
4. 负向用例（均按预期 rc=1）：stale `kpm-proof.json`；skip 记录与 Image SHA 不一致；`.config` 含 `CONFIG_KPM=y`。
5. `ENABLE_KPM=true` mock 路径：`apply_kpm.sh` rc=0，生成 `kpm-proof.json` 与 `Image.pre-kpm`，`Image` 被替换；`verify_kpm.sh` rc=0；篡改锁定 SHA 后 `apply_kpm.sh` rc=1 并输出 mismatch。
6. `package_anykernel3.sh` 模拟：`ENABLE_KPM=false` 生成普通 `...-unknown.zip` + `.sha256`；`ENABLE_KPM=true` 生成 `...-unknown-KPM.zip` + `.sha256`，`kernel.string` 追加 ` + KPM`；普通/KPM 各重复 5 次均 rc=0。

## 5. 待 GitHub Actions 与真机验证

1. 手动触发 `Kernel Build`，`enable_kpm=false`：确认 Step 10 显示 skipped，Step 11 Verify success，Step 12 生成普通 `OnePlus-Ace3-astonc-LineageOS24-FinaSU-v2.2.3-SUSFS-v2.4.0-<sha>.zip` 与 `.sha256`，artifact 含 `kpm-disabled.json` 且无 `kpm-proof.json`。
2. 手动触发 `Kernel Build`，`enable_kpm=true`：确认 Step 10 下载 `kptools-linux`（`4964fe04…`）与 `kpimg-linux`（`e3277219…`）均通过锁定 SHA-256 校验，生成 `kpm-proof.json` 与 `...-KPM.zip`，Step 11 Verify success。
3. 真机：先在备份 boot 分区后用 `fastboot boot` 临时引导普通构建，再验证 KPM 构建；KPM 产物真机状态以 `README.md` 为准。

## 6. 回滚

- 若需回退本次修复：`git revert <本次修复提交>`。
- 若后续上游再次重传资产导致 KPM=true 构建 sha256 失败：属于锁定门禁按设计生效；处理方式是核对 Release API digest 与 CI 实测值后更新 `locks/sources.json` 并保留 `previous_sha256` 审计字段，而不是删除 SHA-256 校验。
