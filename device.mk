#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

TARGET_DEVICE_PATH := device/samsung/j2y18lte

# SoC family
TARGET_QCOM_SOC := msm8917
TARGET_QCOM_SOC_FAMILY := msm8937
TARGET_HAS_IR := false
TARGET_SUPPORTS_SUSPEND := true

# There are no drivers for these yet
TARGET_HAS_VIBRATOR := false
TARGET_SENSORS_HAL := none

# Hardware video codecs, see "Media" below
TARGET_MEDIA_C2_HAL := v4l2_codec2
TARGET_V4L2_CODEC2_USE_EXAMPLE_CONFIGURATION := false

# The J2 7.1.3 kernel has no TrustZone/TEE support. options.mk therefore
# selects the default software KeyMint HAL.

include device/mainline/qcom-common/optional/options.mk

# Inherit from mainline/qcom-common
$(call inherit-product, device/mainline/qcom-common/mainline_qcom-common.mk)

# Hardware features
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/handheld_core_hardware.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/handheld_core_hardware.xml

PRODUCT_PACKAGES += \
    j2y18lte-unavailable-hardware.xml

PRODUCT_SYSTEM_PROPERTIES += \
    config.disable_cameraservice=true

# Proprietary files (run extract-files.py first)
$(call inherit-product, vendor/samsung/j2y18lte/j2y18lte-vendor.mk)

# Keylayout for the capacitive Home / Back / App switch keys
PRODUCT_COPY_FILES += \
    $(TARGET_DEVICE_PATH)/keylayout/sec_touchkey.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/sec_touchkey.kl

# Audio
TARGET_AUDIO_MAINLINE_UCM_PROFILES := base
PRODUCT_PACKAGES += \
    alsa-ucm-conf-files-codecs_msm8953-wcd \
    alsa-ucm-conf-j2y18lte

# Boot animation / screen: 540x960, 240 dpi
TARGET_SCREEN_HEIGHT := 960
TARGET_SCREEN_WIDTH := 540

# Display density of the stock firmware
PRODUCT_AAPT_PREF_CONFIG := hdpi
PRODUCT_VENDOR_PROPERTIES += \
    ro.sf.lcd_density=240

# Compile more of the framework ahead of time
PRODUCT_DEX_PREOPT_BOOT_IMAGE_PROFILE_LOCATION += \
    $(TARGET_DEVICE_PATH)/boot-image-profile-extra.txt

# Compile Settings fully: its Compose lists stutter when parts are interpreted or compiled while
# scrolling. Other apps open faster with the profiles that Android collects.
PRODUCT_DEXPREOPT_SPEED_APPS += \
    Settings

# Dalvik heap (1.5 GB RAM; there is no phone-hdpi-1024 heap profile)
$(call inherit-product, frameworks/native/build/phone-xhdpi-1024-dalvik-heap.mk)

# Graphics: Skia has workarounds for the Qualcomm driver, selected by the renderer name,
# that make Mesa slower. Also avoid effects that are too slow for this GPU.
PRODUCT_SYSTEM_PROPERTIES += ro.config.avoid_gfx_accel=true
PRODUCT_VENDOR_PROPERTIES += vendor.mesa.force.gl.renderer=Mesa-a306a

# OpenGL ES 3.0. The common tree looks at the GPU for this, but too early in the
# boot, before the GPU is known
PRODUCT_VENDOR_PROPERTIES += ro.opengles.version=196608

# Shared memory: this kernel has no ashmem. The vendor partition may not set this property.
PRODUCT_SYSTEM_PROPERTIES += sys.use_memfd=true

# The display can't scan out UBWC buffers. msm_drm_quirks sets this as well, but gives up
# if the display driver loads late, and then every frame is rejected.
PRODUCT_VENDOR_PROPERTIES += vendor.minigbm.avoid_ubwc=true

# Init / fstab
PRODUCT_PACKAGES += \
    fstab.j2y18lte \
    init.j2y18lte.charger.rc \
    init.j2y18lte.rc \
    ueventd.j2y18lte.rc \
    zram.rc

# Kernel
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false

# Kernel modules (kept as an empty load list for init's modprobe call)
PRODUCT_PACKAGES += \
    modules.load.normal

# Media
PRODUCT_COPY_FILES += \
    $(TARGET_DEVICE_PATH)/media/media_codecs_c2.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_c2.xml

PRODUCT_VENDOR_PROPERTIES += \
    debug.stagefright.c2-poolmask=0xf70000 \
    ro.vendor.v4l2_codec2.decode_concurrent_instances=4 \
    ro.vendor.v4l2_codec2.decoder.input_buffer_size_1080p=2097152 \
    ro.vendor.v4l2_codec2.decoder.supported.h264=true \
    ro.vendor.v4l2_codec2.decoder.supported.hevc=true \
    ro.vendor.v4l2_codec2.decoder.supported.vp8=true \
    ro.vendor.v4l2_codec2.encode_concurrent_instances=2 \
    ro.vendor.v4l2_codec2.encoder.supported.h264=true

# Overlays
DEVICE_PACKAGE_OVERLAYS += \
    $(TARGET_DEVICE_PATH)/overlays/overlay

# Shipping API level
TARGET_FOLLOWS_LATEST_SHIPPING_API_LEVEL := true

# VINTF
TARGET_FOLLOWS_LATEST_VINTF_TARGET_LEVEL := true

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(TARGET_DEVICE_PATH) \
    kernel/mainline/configs

# ZRAM: zram.rc turns swap on when this is set
PRODUCT_VENDOR_PROPERTIES += \
    persist.sys.zram_enabled=1
