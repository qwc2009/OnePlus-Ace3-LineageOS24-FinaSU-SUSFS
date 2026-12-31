# SUSFS patch provenance

- Upstream: `https://gitlab.com/simonpunk/susfs4ksu`
- Android 13 / 5.15 branch: `gki-android13-5.15`
- Pinned branch commit: `9817513a5b7319c90837c9e2c1a5323cc035d271` (SUSFS v2.4.0)
- FinaSU v2.4.0 contract master pin: `ec03d0c73b821afa1d5037d6d493216f59744fcb`
- Adaptation source: `qwc2009/OnePlus-Ace3-LineageOS24-SukiSU-SUSFS` at `448ecd70a2e263c9860f1f3f847b872941f64088`
- Original file: `patches/susfs/50_add_susfs_in_gki-android13-5.15-lineage-5.15.227.patch`
- SHA-256: `d36aacc15a0616acac6069db0b61dd182768d9f9a5afdae4a758549dbf77691c`
- Upstream refresh: kernel-side fixes synced from `c3ab23fd300e98c7a6a35549043ce19fed93bc47` to `9817513a5b7319c90837c9e2c1a5323cc035d271` (`susfs_is_inode_sus_path`: root allowed apps always see sus paths; `selinuxfs` fake_status READ_ONCE/WRITE_ONCE; `susfs_init` brace fix). KernelSU-side patch changes are not applied; FinaSU supplies the driver side via `kernel/extension/susfs.c`.
- Target kernel: `b12f70fa997a3b9081df8ed64751a3f73ed58bb4` (Linux 5.15.227)
- Previous target kernel: `5d280e265c5e2f65ada832b386952b5f38d02c92` (feature/thermal-only fast-forward, no overlap with the patch file set)

The file is retained as an adaptation candidate only. Static checks passed, but compilation, linking, module ABI and boot have not been verified. SukiSU-Nova drivers and Root integration are excluded.
