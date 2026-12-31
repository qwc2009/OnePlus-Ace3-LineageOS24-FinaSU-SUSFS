# SUSFS compatibility status

## Static checks completed

- `git apply --check --cached` against the clean kernel HEAD index: PASS.
- Candidate file-set comparison and reverse-apply check on the patched audit tree: PASS.
- FinaSU v2.3.0 `kernel/tools/check_susfs_inline.sh`: PASS（v2.3.0 官方 `kernel/setup.sh --dir` 集成到干净 Linux 5.15.227 树（锁定提交 `b12f70fa997a3b9081df8ed64751a3f73ed58bb4`，本地以 `5d280e26` + 目标差异补丁复核），SUSFS 候选补丁（仍为上游 `9817513a5b7319c90837c9e2c1a5323cc035d271` 快照，SHA-256 `d36aacc1…7691c`，未升级）应用后复检，`git apply` 与 inline 检查均 rc 0）。
- All 12 required direct entry points are present in the candidate patch.

## Not yet verified

- Final merged `.config`.
- Compilation and linking of `vmlinux` and modules.
- ABI compatibility with the target LineageOS build's vendor modules.
- AnyKernel3 repacking and boot.
- Root, SUSFS and SELinux behavior on device.

Passing these static checks does not establish runtime compatibility.
