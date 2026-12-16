# OnePlus Ace 3 — LineageOS 24 FinaSU + SUSFS Kernel

独立内核项目，目标设备为 **OnePlus Ace 3（PJE110 / astonc）**。

## 目标配置

- LineageOS 24
- Linux 5.15.227 / LineageOS `android_kernel_oneplus_sm8550`
- FinaSU v2.0.6 Built-In（`2021267c6a532ebe46354cfeb6211baf15919d13`）
- SUSFS v2.4.0 Inline
- 可选 KernelPatch KPM（`workflow_dispatch` 勾选 `enable_kpm`，默认关闭；实现与审查见 [docs/KPM.md](docs/KPM.md)）
- AnyKernel3
- GitHub Actions

## 项目状态

- [x] 创建独立仓库并初始化 `main`
- [x] 源码与依赖锁定文档
- [x] 可复现源码准备脚本
- [x] FinaSU Built-In 集成
- [x] SUSFS Inline 适配与静态检查
- [x] 内核配置、构建与 CI（含 ThinLTO）
- [x] astonc AnyKernel3 打包（静态验证）
- [x] 可选 KPM 集成：KernelPatch 0.14.0 kpimg 注入 + 配置/镜像校验门禁（默认关闭，`-KPM` 命名）
- [x] FinaSU v2.0.6 升级（官方 `setup.sh --dir` 集成验证、SUSFS Inline 复检、UAPI/配置审查，见 [docs/FINASU_v2.0.6_UPGRADE.md](docs/FINASU_v2.0.6_UPGRADE.md)）
- [ ] 完整编译/链接验证（由用户手动触发 CI）
- [ ] KPM 构建真实 CI 编译与真机加载验证
- [ ] 真机启动、Root 与 SUSFS 功能验证

尚未验证的功能不会标记为完成。旧仓库只作为 SUSFS 适配参考，不继承 SukiSU-Nova Root 驱动、Root 集成方式、构建脚本或 Workflow。
