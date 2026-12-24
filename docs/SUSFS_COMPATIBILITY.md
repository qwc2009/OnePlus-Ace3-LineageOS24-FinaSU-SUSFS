# SUSFS compatibility status

## Static checks completed

- `git apply --check --cached` against the clean kernel HEAD index: PASS.
- Candidate file-set comparison and reverse-apply check on the patched audit tree: PASS.
- FinaSU v2.1.1 `kernel/tools/check_susfs_inline.sh`: PASS（v2.1.1 官方 `kernel/setup.sh --dir` 集成到干净 Linux 5.15.227 树（锁定提交 `5d280e265c5e2f65ada832b386952b5f38d02c92`），SUSFS 候选补丁应用后复检）。
- All 12 required direct entry points are present in the candidate patch.

## Not yet verified

- Final merged `.config`.
- Compilation and linking of `vmlinux` and modules.
- ABI compatibility with the target LineageOS build's vendor modules.
- AnyKernel3 repacking and boot.
- Root, SUSFS and SELinux behavior on device.

Passing these static checks does not establish runtime compatibility.
