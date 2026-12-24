### AnyKernel3 configuration for OnePlus Ace 3 (astonc), LineageOS 24
properties() { '
kernel.string=LineageOS 24 FinaSU v2.1.1 Built-In + SUSFS v2.4.0 Inline
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=astonc
device.name2=OP5CF9L1
device.name3=PJE110
device.name4=
device.name5=
# Left empty intentionally: LineageOS 24 Android release is not asserted here.
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties

boot_attributes() {
set_perm_recursive 0 0 755 644 $RAMDISK/*;
set_perm_recursive 0 0 750 750 $RAMDISK/init* $RAMDISK/sbin;
} # end attributes

# boot shell variables
BLOCK=/dev/block/bootdevice/by-name/boot;
IS_SLOT_DEVICE=1;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

# Replace only the kernel image; retain the installed boot ramdisk and DTB.
split_boot;
flash_boot;
