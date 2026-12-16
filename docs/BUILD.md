# Build design

构建将锁定源码拉取到 `work/`（不纳入项目仓库）。源码锁、工具链与 FinaSU 管理器证书参数均已固定在 `locks/sources.json` 与 `config/`。

构建流程：拉取锁定源码 -> FinaSU Built-In 集成 -> 应用 SUSFS 候选补丁并执行 Inline 检查 -> 合并 LineageOS 片段与项目配置 -> 生成 UAPI 头文件 -> 编译 Image 与 dtbs -> 打包 AnyKernel3。

任一正式构建须由维护者手动触发 GitHub Actions `workflow_dispatch`，不在提交后自动运行。

## 内核配置

- 基配置：`gki_defconfig` 加 `vendor/kalama_GKI.config`、`vendor/oplus/kalama_GKI.config`、`vendor/debugfs.config`
- 叠加片段：`config/finasu-builtin.config`、`config/thinlto.config`
- LTO：`CONFIG_LTO_CLANG_THIN=y`，关闭 `CONFIG_LTO_CLANG_FULL` 与 `CONFIG_LTO_NONE`，由 `scripts/check_lto_config.sh` 在配置合并后与构建前校验

## AnyKernel3 打包

`scripts/package_anykernel3.sh` 读取 `work/out/arch/arm64/boot/Image` 与 `work/anykernel3`（锁定提交 `41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1`）：

- 覆盖写入 `packaging/anykernel/anykernel.sh`（设备检查接受 `astonc` / `OP5CF9L1` / `PJE110`）
- 生成 `work/artifacts/OnePlus-Ace3-astonc-LineageOS24-FinaSU-v2.0.6-SUSFS-v2.4.0-<kernel-short-sha>[-KPM].zip`
- 校验 zip 必要条目与 `Image` 字节大小，并生成同名 `.sha256`
- 由 CI 的 `Upload kernel artifacts` 步骤上传

## 当前验证边界

真实构建尚未完成；完整编译、链接、模块 ABI、AnyKernel3 真机刷入、开机、FinaSU Root 与 SUSFS 功能均待验证。AnyKernel3 打包脚本仅在本地模拟目录做过静态/打包验证，不等同于真机刷入验证。
