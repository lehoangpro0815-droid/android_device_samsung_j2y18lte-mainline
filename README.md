Currently testing the build
# LineageOS 24.0 (Android 17) for Samsung Galaxy J2 Pro 2018

Unofficial arm64 device tree for **SM-J250F/G (`j2y18lte`)** with a mainline
Linux kernel and open source Android HALs. This is a port in progress: it has
**not been built or booted as a complete Android 17 system yet**. Do not rely
on it for calls or emergency services.

Hardware: Qualcomm MSM8917 (Snapdragon 425), 1.5 GB RAM, 540x960
display at 240 dpi, SM5703 PMIC/charger/fuel gauge/MUIC, EA8061S panel,
IST3038H touchscreen, ABOV A96T316AU capacitive touch keys.

It targets the J2 Pro hardware directly, not an MSM8226/Cheip image and not the
J4+ (`j4primelte`) device tree. The J4+ mainline stack is used only as a
software blueprint.

## What is different from the J4+ mainline tree

- Kernel: [youheng7185/linux_j2y18lte](https://github.com/youheng7185/linux_j2y18lte)
  Linux **7.1.3**, pinned to
  `8bb699b74290241cd47617184f13006bc215e1a4`. The J4+ kernel (7.3) does not
  have the J2 Pro drivers/DTS.
- Boot chain: J2 Pro does **not** use lk2nd. `mkbootimg.mk` keeps the stock
  Samsung QCDT template, fills every FDT slot with the freshly built
  `msm8917-samsung-j2y18lte.dtb`, and repacks the AOSP boot/recovery image in
  Samsung's legacy layout (`dt_size` at offset 40, kernel base `0x80000000`,
  kernel `0x80008000`, ramdisk `0x82000000`, tags `0x81e00000`).
- Hardware drivers: panel (EA8061S/AMS498QV01), touch (IST3038H), touch keys
  (A96T316AU), PMIC/charger/fuel gauge (SM5703), MUIC (SM5502/SM5703), audio,
  Venus and WCNSS are already built in by `msm8917_defconfig`.
- Display: 540x960, 240 dpi, capacitive Home/Back/App switch keys; no
  navigation bar.
- Security: the J2 7.1.3 kernel has no TrustZone/TEE/RPMB support, so the
  custom J4+ KeyMint/Weaver services are not used. The default software
  KeyMint HAL is selected.

## Status

| Expected to work once built | Not working / not implemented |
|---|---|
| Display, GPU (Adreno 308 with Mesa), touch | Camera |
| Wi-Fi, Bluetooth (using the J2 calibration blob) | Modem: calls, SMS, mobile data |
| Speaker, microphone, headphones | Sensors, vibration, NFC |
| Video unit: H.264/HEVC/VP8 decoding, H.264 encoding | Fast charging; the kernel limits input current |
| Charging (including offline charging), deep sleep | Recovery updates / OTA, SELinux enforcing |
| Hardware navigation keys | Full Android 17 bring-up has not been tested on hardware |

The graphics/audio/media userspace is open source (`Mesa`,
`drm_hwcomposer-upstream`, `minigbm-upstream`, `v4l2_codec2`, `tinyhal`/ALSA
UCM). The J2 stock vendor blobs are 32-bit only and cannot be used as the
arm64 vendor stack. Only the J2 Wi-Fi NV calibration file is taken from stock.

## Repositories

`local_manifest.xml` fetches the complete mainline-kernel LineageOS 24.0 stack.
The important repositories are:

| Repository | Path | Contents |
|---|---|---|
| this device tree (`lehoangpro0815-droid/android_device_samsung_j2y18lte-mainline`) | `device/samsung/j2y18lte` | J2 Pro device tree |
| [youheng7185/linux_j2y18lte](https://github.com/youheng7185/linux_j2y18lte) | `kernel/mainline/msm89x7-mainline` | J2 Pro Linux 7.1.3 kernel, pinned commit |
| LineageOS mainline `common` and `qcom-common` | `device/mainline/*` | shared mainline HAL/init integration |
| pereta55's `frameworks_base`, `mesa`, `v4l2_codec2` and `drm_hwcomposer-upstream` forks | matching paths | LineageOS plus MSM8917/Adreno 308 fixes |

The kernel source itself is not duplicated in this repository; GPL source is
the upstream repository at the pinned commit above.

## Build

A full LineageOS 24.0 build needs a large disk (roughly 200–300 GB) and plenty
of RAM (32 GB plus swap may still be tight). Install the normal LineageOS build
packages for your distribution plus `pahole`/`dwarves` (needed for BTF) and
`python3`. No `gcc-arm-none-eabi` or lk2nd is needed.

```sh
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs
curl -fL --create-dirs -o .repo/local_manifests/j2y18lte.xml \
  https://raw.githubusercontent.com/lehoangpro0815-droid/android_device_samsung_j2y18lte-mainline/lineage-24.0/local_manifest.xml
repo sync -c
```

### Wi-Fi calibration blob

The only proprietary file is the J2 Pro WCNSS NV calibration file. Extract it
from the stock **SM-J250F/G** firmware (not from J4+ firmware):

```sh
mkdir -p /tmp/j2stock
# From the stock AP (contents may be named vendor.img.ext4.lz4 or similar)
lz4 -dc vendor.img.ext4.lz4 > /tmp/j2stock/sparse.img
simg2img /tmp/j2stock/sparse.img /tmp/j2stock/vendor.img
cd device/samsung/j2y18lte
./extract-files.py /tmp/j2stock
```

`extract-files.py` verifies the SHA-1 and installs the blob at
`vendor/firmware/qcom/j2y18lte/wcnss_nv.bin`. `scripts/mkdtbimg.py` patches
the compiled DTB's WCNSS firmware-name string to this path, so mainline's
unused `/vendor/firmware/wlan/prima/WCNSS_qcom_wlan_nv.bin` symlink does not
collide with it.

### Build images

```sh
source build/envsetup.sh
breakfast lineage_j2y18lte
m
```

Signing keys are optional for local testing; create your own before
publishing builds:

```sh
device/samsung/j2y18lte/scripts/make-release-keys.sh
```

The resulting images are in `out/target/product/j2y18lte/`.

## Install

**This erases the phone and changes its partition table.** Back up everything
first, especially `efs`/`modemst1`/`modemst2`, `persist`, the stock `boot` and
the full GPT. Without EFS the IMEI is permanently lost. Keep a copy of the GPT
backup made by the repartition script.

1. Unlock the bootloader and install a working TWRP recovery.
2. The stock J2 Pro has **no vendor partition**. Boot TWRP and run:

   ```sh
   cd device/samsung/j2y18lte
   ADB_SERIAL=<your-serial> ./scripts/make_vendor_partition.sh
   ```

   The script verifies the stock layout, backs up the GPT to `./gpt-backup`,
   shrinks the userdata filesystem to about 9.77 GiB, shrinks p48 (`userdata`)
   to 10,568,597,504 bytes and creates p49 (`vendor`, 1 GiB). The tree's
   `vendor.img` is 512 MiB and fits. Reboot to recovery after it finishes.

3. Flash the build's `boot.img`, `system.img`, `vendor.img` and, on the first
   install, format `userdata` and `omr` (which becomes `/metadata`). You can
   use `samloader`/Odin where a partition is accepted, or from TWRP copy the
   images to the phone and write them to the matching `/dev/block/by-name/`
   partition with `dd`. Double-check the target partition before writing.

   ```sh
   # Example from TWRP; verify serial and partition names first!
   adb push out/target/product/j2y18lte/boot.img   /tmp/boot.img
   adb push out/target/product/j2y18lte/vendor.img /tmp/vendor.img
   adb shell dd if=/tmp/boot.img   of=/dev/block/by-name/boot   bs=1M
   adb shell dd if=/tmp/vendor.img of=/dev/block/by-name/vendor bs=1M
   # system.img is large: push it to /sdcard (or external SD) instead of /tmp
   ```

4. Keep TWRP in `recovery`. First boot can take a long time. Always flash
   `boot.img`, `system.img` and `vendor.img` from the same build; the kernel
   refuses modules from another build.

SELinux is permissive in this bring-up configuration. Do not expose the phone
to untrusted networks or use it as a daily driver yet.

## Logs

```sh
adb shell dmesg | tail -100
adb shell cat /proc/last_kmsg 2>/dev/null | tail -100
adb shell logcat -d | tail -200
```

If adb is unavailable, the kernel log is on `ttyMSM0`/`tty0` and can be read
from TWRP's terminal or `/proc/last_kmsg`.
