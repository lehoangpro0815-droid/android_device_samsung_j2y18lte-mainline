#
# Samsung Galaxy J2 Pro 2018 (j2y18lte) - mainline Android
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/samsung/j2y18lte

# SoC (must be set before including qcom-common)
TARGET_QCOM_SOC := msm8917
TARGET_QCOM_SOC_FAMILY := msm8937

# Inherit from mainline/qcom-common
include device/mainline/qcom-common/BoardConfigMainlineQcomCommon.mk

# J2 Pro boots a direct Samsung/QCOM legacy image with a QCDT device tree.
# Do not build or use lk2nd, which the shared msm8937 board config enables
# by default and which has no j2y18lte target.
TARGET_LK2ND_PLATFORM :=
TARGET_LK2ND_ACTUAL_BOOTIMG_OFFSET :=

# A/B
AB_OTA_UPDATER := false

# Architecture: 64-bit kernel/userspace, allow 32-bit apps
TARGET_SUPPORTS_64_BIT_APPS := true
TARGET_SUPPORTS_32_BIT_APPS := true

# Samsung's LK only boots images containing a Samsung/QCOM QCDT. The custom
# mkbootimg.mk packs the standard AOSP boot/recovery output into that layout.
BOARD_CUSTOM_BOOTIMG := true
BOARD_CUSTOM_BOOTIMG_MK := $(DEVICE_PATH)/mkbootimg.mk

# Load addresses of the stock j2y18lte boot image (base 0x80000000):
# kernel 0x80008000, ramdisk 0x82000000, tags 0x81e00000.
BOARD_MKBOOTIMG_ARGS := \
    --kernel_offset 0x00008000 \
    --ramdisk_offset 0x02000000 \
    --tags_offset 0x01e00000

# Boot parameters for bring-up. Android userspace uses the mainline common
# parameters; the J2 kernel needs its own hardware name so init picks up
# init.j2y18lte.rc.
BOARD_KERNEL_CMDLINE += \
    androidboot.hardware=j2y18lte \
    androidboot.serialconsole=0 \
    console=tty0 \
    loglevel=8 \
    androidboot.selinux=permissive \
    audit=0 \
    $(MAINLINE_COMMON_ANDROIDBOOT_PARAMS) \
    $(MAINLINE_COMMON_KERNEL_PARAMS) \
    $(MAINLINE_QCOM_KERNEL_PARAMS) \
    $(MAINLINE_QCOM_SOC_ANDROIDBOOT_PARAMS) \
    $(MAINLINE_QCOM_SOC_KERNEL_PARAMS)

# Kernel
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_SOURCE := kernel/mainline/msm89x7-mainline
TARGET_KERNEL_CLANG_COMPILE := true

# Base = the J2 maintenance defconfig from youheng7185/linux_j2y18lte;
# j2y18lte.config adds Android 17 requirements on top of it.
TARGET_KERNEL_CONFIG := msm8917_defconfig

# Note: the J2 kernel tree has no kernel/configs/b/android-6.12 directory.
TARGET_KERNEL_CONFIG_EXT := \
    $(DEVICE_PATH)/kconfigs/j2y18lte.config \
    kernel/mainline/configs/fragments/android-base-pre/common.config \
    kernel/mainline/configs/fragments/android-base-pre/arm64.config \
    kernel/mainline/configs/fragments/android-base-conditional/CONFIG_ARM64-y.config \
    kernel/mainline/configs/fragments/common.config \
    kernel/mainline/configs/fragments/y/fbcon.config \
    kernel/mainline/configs/fragments/n/disable-clang-hardening-features.config \
    kernel/mainline/configs/fragments/n/faster-build-time.config

TARGET_AUTO_COLLECT_KERNEL_MODULE_DEPS := true

# All display, touch, PMIC, audio, Venus and WCNSS drivers of the J2 kernel
# are built in. Leave the module load lists empty so the build never expects
# J4-only modules; any modules that are built are still installed for
# modalias loading.
BOARD_RECOVERY_RAMDISK_KERNEL_MODULES_LOAD :=
BOARD_VENDOR_KERNEL_MODULES_LOAD :=
RECOVERY_KERNEL_MODULES :=

# OTA
TARGET_OTA_ASSERT_DEVICE := j2y18lte,j2y18ltexx

# Partitions (sizes from the stock J2 Pro PIT and the p49 vendor repartition)
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864

# Filesystem
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USERIMAGES_USE_EXT4 := true

BOARD_CACHEIMAGE_PARTITION_SIZE := 106954752
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 3514826752
BOARD_SYSTEMIMAGE_EXTFS_INODE_COUNT := -1
# No stock vendor partition: p49 is created by scripts/make_vendor_partition.sh
# as a 1 GiB partition; the 512 MiB vendor image fits comfortably.
BOARD_VENDORIMAGE_PARTITION_SIZE := 536870912
BOARD_VENDORIMAGE_EXTFS_INODE_COUNT := -1
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
# userdata is shrunk from 12348030976 bytes when p49 is created.
BOARD_USERDATAIMAGE_PARTITION_SIZE := 10568597504
TARGET_COPY_OUT_VENDOR := vendor
# The PIT has no metadata partition: "omr" is mounted there, see the fstab
BOARD_USES_METADATA_PARTITION := true
BOARD_FLASH_BLOCK_SIZE := 131072

# Recovery
TARGET_RECOVERY_DENSITY := hdpi
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/fstab/fstab.j2y18lte

# SELinux
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/private
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor
