
# OnePlus Ace 3 — LineageOS 24 FinaSU + SUSFS Kernel

[简体中文](#简体中文)

---

## 简体中文

一个面向 **OnePlus Ace 3（PJE110 / astonc）** 的独立内核项目。

基于 LineageOS 24 内核源码，集成 FinaSU Built-In 与 SUSFS Inline，并提供可复现的 GitHub Actions 自动化构建流程。

本项目独立维护，不依赖旧 SukiSU-Nova 项目的 Root 驱动、Root 集成方式或构建工作流。

## 目标配置

| 项目 | 配置 |
|---|---|
| 设备 | OnePlus Ace 3 |
| 设备代号 | astonc |
| 型号 | PJE110 |
| ROM | LineageOS 24 |
| Kernel | Linux 5.15.227 |
| Root | FinaSU v2.3.0 Built-In |
| SUSFS | v2.4.0 Inline |
| 编译优化 | ThinLTO |
| 打包方式 | AnyKernel3 |
| 构建平台 | GitHub Actions |

## 核心功能

### FinaSU Built-In

- 集成 FinaSU v2.3.0。
- 包含 v2.3.0 驱动侧 SELinux 策略修复（更新规则后 `/sys/fs/selinux/policy` 读取）。
- 使用 Built-In 集成方式。
- 按照 FinaSU 要求配置内核选项。
- 不使用 SukiSU-Nova 的 Root 驱动或集成代码。

### SUSFS Inline

- 集成 SUSFS v2.4.0。
- 使用 Inline 适配方案。
- 保留 SUSFS 所需的内核配置。
- 构建阶段执行 Inline 适配检查。

### ThinLTO

- 使用 ThinLTO 进行内核链接优化。
- 不使用 Full LTO 配置。
- 构建工具链和源码版本进行锁定。

### 可选 KernelPatch KPM

本项目提供可选 KernelPatch KPM 集成。

- KernelPatch：0.14.0。
- 使用独立 kpimg 注入方式。
- 使用 kptools 完成镜像注入。
- 提供 SHA-256 校验及构建验证。
- 默认关闭，不影响普通内核构建；关闭时完全跳过 KernelPatch 资产下载、SHA-256 校验与注入，也不调用 kptools。

KPM 相关实现、兼容性分析及风险说明：

[KernelPatch KPM Integration](docs/KPM.md)

**注意：KPM 版本尚未完成真机启动及加载验证，不建议未经测试直接刷入日常使用设备。**

## 项目状态

### 已完成

- [x] 独立仓库创建与初始化
- [x] 源码及依赖版本锁定
- [x] 可复现源码准备脚本
- [x] FinaSU v2.3.0 Built-In 集成
- [x] SUSFS v2.4.0 Inline 适配
- [x] SUSFS 静态检查
- [x] 内核配置及 ThinLTO 构建
- [x] Linux Kernel Image 编译
- [x] DTB 编译
- [x] AnyKernel3 打包
- [x] SHA-256 校验文件生成
- [x] 可选 KPM 集成及校验流程
- [x] GitHub Actions 完整构建成功

### 尚待验证

- [ ] OnePlus Ace 3 真机启动测试
- [ ] FinaSU Root 授权及功能测试
- [ ] SUSFS 实际功能测试
- [ ] KPM 真机启动及加载测试

**说明：CI 构建成功不代表所有功能均已通过真机验证。**

## 兼容性说明

当前构建目标：

- OnePlus Ace 3（PJE110 / astonc）
- LineageOS 24
- Linux 5.15.227

本项目并未承诺兼容以下环境：

- OxygenOS / ColorOS
- 其他 Android ROM
- 其他设备型号
- 不同内核版本

请勿在未经验证的设备或系统上尝试刷入。

## 安装说明

### 刷入前准备

1. 确认设备为 OnePlus Ace 3（PJE110）。
2. 确认当前运行 LineageOS 24。
3. 确认下载的内核版本与当前系统匹配。
4. 备份当前正在使用的 boot 分区。
5. 确保设备具备可用的恢复及救砖方式。

### 刷入方式

1. 从 GitHub Releases 下载对应 AnyKernel3 ZIP。
2. 使用支持 AnyKernel3 ZIP 的 Recovery 刷入。
3. 等待刷入过程完成。
4. 重启设备。
5. 检查系统启动情况及 Root 功能。

如果设备无法正常启动，请使用预先备份的对应 boot 镜像恢复。

**重要：不要在不同 ROM、不同设备或未经确认的内核环境下直接刷入。**

## 下载

正式发布的内核及校验文件统一放在 GitHub Releases。

[前往 Releases 下载](https://github.com/qwc2009/OnePlus-Ace3-LineageOS24-FinaSU-SUSFS/releases)

每个正式构建应提供：

- AnyKernel3 ZIP
- 对应 SHA-256 校验文件

### SHA-256 校验

下载 ZIP 和对应 `.sha256` 文件后，可以使用以下命令校验：

```bash
sha256sum -c 文件名.zip.sha256
```

校验通过后再进行刷入。

## 自动化构建

本项目使用 GitHub Actions 构建。

构建工作流：

`.github/workflows/kernel-build.yml`

支持手动触发：

- 获取锁定版本的源码
- 安装锁定版本 Clang 工具链
- 集成 FinaSU Built-In
- 应用 SUSFS Inline 适配
- 执行内核配置
- 编译 Kernel Image 和 DTB
- 可选 KernelPatch KPM 注入
- 执行 KPM 状态校验
- AnyKernel3 打包
- 生成 SHA-256 校验文件
- 上传构建产物

### 构建选项

| 选项 | 默认值 | 说明 |
|---|---|---|
| enable_kpm | false | 是否启用 KPM |
| kpm_superkey | 空 | 自定义 KPM SuperKey，留空时自动生成 |

普通构建不会启用 KPM。

[Kernel Build Workflow](https://github.com/qwc2009/OnePlus-Ace3-LineageOS24-FinaSU-SUSFS/actions/workflows/kernel-build.yml)

## 技术文档

| 文档 | 说明 |
|---|---|
| [Source Audit](docs/SOURCE_AUDIT.md) | 源码及兼容性审查 |
| [KPM Integration](docs/KPM.md) | KernelPatch KPM 集成说明 |
| [Source Locks](locks/sources.json) | 源码及依赖版本锁定 |

## 致谢

感谢以下项目及开发者提供的开源工作：

- [LineageOS](https://github.com/LineageOS)
- [FinaSU](https://github.com/LyraVoid/FinaSU)
- [SUSFS](https://gitlab.com/simonpunk/susfs4ksu)
- [KernelPatch](https://github.com/bmax121/KernelPatch)
- [AnyKernel3](https://github.com/osm0sis/AnyKernel3)

## 免责声明

本项目仅供技术研究、学习及交流使用。

刷入内核存在设备无法启动、数据丢失及其他风险。

请在刷入前自行备份重要数据及原始 boot 镜像。

使用者应自行承担刷入及使用过程中产生的风险。

