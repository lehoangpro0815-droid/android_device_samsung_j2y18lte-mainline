#!/usr/bin/env bash
# Create an independent "vendor" GPT partition on j2y18lte by shrinking the
# single large userdata partition. J2 Pro has no stock vendor partition and
# mainline Android needs one.
#
# Layout (512-byte sectors, disk has 30777344 sectors, last usable 30777310):
#   userdata  p48: 8036352 .. 28678143  (~9.84 GiB, stock is .. 30777303)
#   vendor    p49: 28678144 .. 30775262 (~1 GiB)
#
# Requirements: TWRP with e2fsck, resize2fs and sgdisk; /data is unmounted by
# the script. The GPT is backed up to the host first. This is destructive:
# back up EFS, boot, system and your data before running it.
#
# Usage (while booted into TWRP):
#   ADB_SERIAL=<serial> ./make_vendor_partition.sh
set -euo pipefail

if [ -n "${ADB_SERIAL:-}" ]; then
    A() { adb -s "$ADB_SERIAL" "$@"; }
else
    A() { adb "$@"; }
fi
SH() { A shell "$1"; }

DISK=/dev/block/mmcblk0
BACKUP_DIR="${BACKUP_DIR:-$PWD/gpt-backup}"
FS_BLOCKS=2560000            # 2,560,000 * 4096 = 9.77 GiB, fits new userdata
UDATA_START=8036352
UDATA_END=28678143
VENDOR_START=28678144
VENDOR_END=30775262
TAIL_SKIP=30777311
TAIL_COUNT=33

mkdir -p "$BACKUP_DIR"

echo "== phase 0: preconditions =="
A get-state
SH "sgdisk --print $DISK" | sed -n '1,8p'
LAYOUT=$(SH "fdisk -l $DISK" | tail -4)
echo "$LAYOUT"
if echo "$LAYOUT" | grep -q "vendor"; then
    echo "ABORT: a vendor partition already exists"
    exit 1
fi
if ! echo "$LAYOUT" | grep -Eq "8036352 +30777303"; then
    echo "ABORT: unexpected userdata layout, refusing to touch the GPT"
    exit 1
fi
SH 'mount | grep -E " /data | /sdcard " || true'

echo "== phase 1: back up GPT to $BACKUP_DIR =="
A exec-out "dd if=$DISK bs=512 count=34 2>/dev/null" > "$BACKUP_DIR/gpt_head.bin"
A exec-out "dd if=$DISK bs=512 skip=$TAIL_SKIP count=$TAIL_COUNT 2>/dev/null" > "$BACKUP_DIR/gpt_tail.bin"
ls -l "$BACKUP_DIR"
python3 - "$BACKUP_DIR/gpt_head.bin" <<'PY'
import sys
d = open(sys.argv[1], 'rb').read()
assert d[510:512] == b'\x55\xaa', 'no MBR signature'
hdr = d[512:512+92]
assert hdr[:8] == b'EFI PART', hdr[:8]
print('GPT header verified')
PY

echo "== phase 1: unmount /data =="
SH 'umount /sdcard 2>/dev/null; umount /data 2>/dev/null; umount -l /data 2>/dev/null; mount | grep " /data " || echo "DATA_UNMOUNTED"'

echo "== phase 1: e2fsck + shrink filesystem to $FS_BLOCKS blocks =="
SH "e2fsck -f -y /dev/block/mmcblk0p48 2>&1 | tail -6"
SH "resize2fs /dev/block/mmcblk0p48 $FS_BLOCKS 2>&1 | tail -5"
SH "dumpe2fs -h /dev/block/mmcblk0p48 2>/dev/null | grep -E 'Block count|Block size|Filesystem state'"

echo "== phase 1: rewrite GPT =="
SH "sgdisk --delete=48 --new=48:$UDATA_START:$UDATA_END --change-name=48:userdata \
      --new=49:$VENDOR_START:$VENDOR_END --change-name=49:vendor --typecode=49:0700 $DISK"
SH "sgdisk --verify $DISK"
SH "sgdisk --print $DISK" | tail -6

echo "== phase 1 done: rebooting to recovery so the kernel re-reads the GPT =="
SH 'sync; reboot recovery' || true
echo "PHASE1_DONE"
