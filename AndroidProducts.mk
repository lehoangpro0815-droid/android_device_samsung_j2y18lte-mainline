#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

PRODUCT_MAKEFILES := \
    aosp_j2y18lte:$(LOCAL_DIR)/aosp_j2y18lte.mk \
    lineage_j2y18lte:$(LOCAL_DIR)/lineage_j2y18lte.mk

$(foreach build_type, user userdebug eng, \
    $(eval COMMON_LUNCH_CHOICES += aosp_j2y18lte-$(build_type)) \
    $(eval COMMON_LUNCH_CHOICES += lineage_j2y18lte-$(build_type)))
