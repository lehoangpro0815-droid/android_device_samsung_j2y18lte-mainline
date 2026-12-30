#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)

# There is no camera or modem driver yet. For the modem, go back to
# full_base_telephony.mk and common_full_phone.mk.
PRODUCT_NO_CAMERA := true

# There are no dynamic partitions to install another system to
PRODUCT_NO_DYNAMIC_SYSTEM_UPDATE := true
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base.mk)
$(call inherit-product, vendor/lineage/config/common_mobile_full.mk)
$(call inherit-product, vendor/lineage/config/wifionly.mk)
PRODUCT_PACKAGES += Contacts

$(call inherit-product, device/samsung/j2y18lte/device.mk)

PRODUCT_NAME := lineage_j2y18lte
PRODUCT_DEVICE := j2y18lte
PRODUCT_BRAND := samsung
PRODUCT_MANUFACTURER := samsung
PRODUCT_MODEL := SM-J250F
