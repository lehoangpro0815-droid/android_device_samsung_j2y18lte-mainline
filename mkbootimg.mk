#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# j2y18lte uses Samsung's legacy boot image with a QCDT appended after the
# ramdisk. The stock QCDT table is kept as a template and every FDT slot is
# filled with the freshly built mainline DTB.

J2_DTBIMAGE_TARGET := $(PRODUCT_OUT)/dtb.img
J2_KERNEL_OUT := $(TARGET_OUT_INTERMEDIATES)/KERNEL_OBJ
J2_DTB := $(J2_KERNEL_OUT)/arch/arm64/boot/dts/qcom/msm8917-samsung-j2y18lte.dtb

# Depend on INSTALLED_KERNEL_TARGET (defined before this file is included)
# rather than TARGET_PREBUILT_INT_KERNEL (defined later in kernel.mk). The
# kernel build also builds the DTBs before that target is complete.
$(J2_DTBIMAGE_TARGET): $(INSTALLED_KERNEL_TARGET) \
		$(DEVICE_PATH)/prebuilts/dtb-stock.img \
		$(DEVICE_PATH)/scripts/mkdtbimg.py
	$(call pretty,"Target J2 Pro QCDT image: $@")
	python3 $(DEVICE_PATH)/scripts/mkdtbimg.py \
		--template $(DEVICE_PATH)/prebuilts/dtb-stock.img \
		--dtb $(J2_DTB) \
		--out $@

$(foreach b,$(INSTALLED_BOOTIMAGE_TARGET), \
    $(eval $(call add-dependency,$(b),$(call bootimage-to-kernel,$(b)))))

$(INSTALLED_BOOTIMAGE_TARGET): $(MKBOOTIMG) $(INTERNAL_BOOTIMAGE_FILES) \
		$(BOOTIMAGE_EXTRA_DEPS) $(J2_DTBIMAGE_TARGET) \
		$(DEVICE_PATH)/scripts/pack-boot-samsung.py
	$(call pretty,"Target boot image: $@")
	$(MKBOOTIMG) --kernel $(call bootimage-to-kernel,$@) \
		$(INTERNAL_BOOTIMAGE_ARGS) $(INTERNAL_MKBOOTIMG_VERSION_ARGS) \
		$(BOARD_MKBOOTIMG_ARGS) --output $@.mkbootimg
	python3 $(DEVICE_PATH)/scripts/pack-boot-samsung.py \
		--input $@.mkbootimg \
		--dtb $(J2_DTBIMAGE_TARGET) \
		--output $@
	$(call assert-max-image-size,$@,$(call get-bootimage-partition-size,$@,boot))

$(INSTALLED_RECOVERYIMAGE_TARGET): $(recoveryimage-deps) \
		$(RECOVERYIMAGE_EXTRA_DEPS) $(J2_DTBIMAGE_TARGET) \
		$(DEVICE_PATH)/scripts/pack-boot-samsung.py
	$(call pretty,"Target recovery image: $@")
	$(call build-recoveryimage-target,$@.mkbootimg,)
	python3 $(DEVICE_PATH)/scripts/pack-boot-samsung.py \
		--input $@.mkbootimg \
		--dtb $(J2_DTBIMAGE_TARGET) \
		--output $@
	$(call assert-max-image-size,$@,$(call get-hash-image-max-size,$(BOARD_RECOVERYIMAGE_PARTITION_SIZE)))
