# Source audit

## Confirmed source locks

See `locks/sources.json`. The kernel top-level Makefile at `b12f70fa997a3b9081df8ed64751a3f73ed58bb4` reports Linux 5.15.227. The previous lock `5d280e265c5e2f65ada832b386952b5f38d02c92` is an ancestor of the current lock (9 commits ahead, 6 changed files: drivers/thermal, drivers/usb/dwc3/gadget.c, include/linux/thermal.h); see `docs/KERNEL_UPGRADE_b12f70fa.md`. The correct Ace 3 device repository is `android_device_oneplus_astonc`; `aston` is not used.

Official LineageOS kernel configuration fragments:

```text
gki_defconfig
vendor/kalama_GKI.config
vendor/oplus/kalama_GKI.config
vendor/debugfs.config
```

Additional device flags: `CONFIG_OPLUS_DEVICE_DTBS=y` and `CONFIG_ASTON_DTB=y`.

## FinaSU Built-In requirements

Required options include `KSU=y`, `KPROBES=y`, `KALLSYMS_ALL=y`, `EXT4_FS=y`, `HEADERS_INSTALL=y`, `THREAD_INFO_IN_TASK=y`, `KSU_SUSFS=y`, `KSU_HOOK_SUSFS_INLINE=y` and `KSU_SUSFS_PRIORITY_UID_FILTER=y`. Builds must pass `KSU_REQUIRE_PREINIT=1` and explicit manager signature size/hash values.
