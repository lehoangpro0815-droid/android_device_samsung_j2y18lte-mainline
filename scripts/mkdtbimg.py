#!/usr/bin/env python3
"""Build a Samsung/Qualcomm QCDT dtb.img for j2y18lte from a mainline DTB.

The stock SM-J250F boot.img (and the dtb.img extracted from it) starts with a
"QCDT" table, followed by five separately page-aligned FDT blobs.  Samsung's
bootloader picks the entry matching the handset and hands that blob to the
kernel; the table itself is not checksummed against the payload.

Keep the stock table and region sizes byte-for-byte and replace the payload of
each FDT region with our compiled DTB (zero padded).  In the DTB string table,
redirect the WCNSS NV firmware path to our vendor-specific copy so it does not
collide with mainline/qcom-common's persist symlink.
"""

import argparse
import os
import struct

FDT_MAGIC = b"\xd0\x0d\xfe\xed"
OLD_FW_DEFAULT = b"wlan/prima/WCNSS_qcom_wlan_nv.bin"
NEW_FW_DEFAULT = b"qcom/j2y18lte/wcnss_nv.bin"


def fdt_regions(buf):
    """Return [(start, end), ...] for every FDT blob in the QCDT payload."""
    starts = []
    i = 0
    while True:
        i = buf.find(FDT_MAGIC, i)
        if i < 0:
            break
        if i % 4 == 0:
            totalsize = struct.unpack(">I", buf[i + 4:i + 8])[0]
            if 0 < totalsize <= len(buf) - i:
                starts.append(i)
        i += 4
    if not starts:
        raise SystemExit("no FDT blobs found in the template")
    bounds = starts + [len(buf)]
    return list(zip(starts, bounds[1:]))


def patch_dtb_firmware(dtb, old, new):
    """Replace a NUL-terminated string in place in the DTB string table."""
    if len(new) > len(old):
        raise SystemExit(
            f"new firmware path {new!r} is longer than {old!r}; "
            "DTB string-table replacement must fit in place"
        )
    needle = old + b"\0"
    if needle not in dtb:
        raise SystemExit(
            f"firmware string {old!r} not found in DTB; "
            "check the WCNSS firmware-name in the device tree"
        )
    replacement = new + b"\0" * (len(needle) - len(new))
    return dtb.replace(needle, replacement), dtb.count(needle)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--template", required=True,
                    help="stock QCDT dtb.img extracted from the factory boot.img")
    ap.add_argument("--dtb", required=True, help="new .dtb to put in every slot")
    ap.add_argument("--out", required=True)
    ap.add_argument("--old-firmware", default=OLD_FW_DEFAULT.decode())
    ap.add_argument("--new-firmware", default=NEW_FW_DEFAULT.decode())
    args = ap.parse_args()

    template = bytearray(open(args.template, "rb").read())
    if template[:4] != b"QCDT":
        raise SystemExit(f"{args.template} is not a QCDT image")

    dtb = open(args.dtb, "rb").read()
    if dtb[:4] != FDT_MAGIC:
        raise SystemExit(f"{args.dtb} is not a flattened device tree")

    old_fw = args.old_firmware.encode()
    new_fw = args.new_firmware.encode()
    dtb, patched = patch_dtb_firmware(dtb, old_fw, new_fw)

    regions = fdt_regions(bytes(template))
    print("stock FDT regions:",
          ", ".join(f"{s:#x}..{e:#x} ({e - s:#x})" for s, e in regions))
    for start, end in regions:
        if len(dtb) > end - start:
            raise SystemExit(
                f"DTB is {len(dtb)} bytes, larger than region {start:#x}..{end:#x}"
            )
        template[start:end] = dtb + b"\x00" * (end - start - len(dtb))

    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    with open(args.out, "wb") as f:
        f.write(template)
    print(f"patched WCNSS firmware path: {old_fw.decode()} -> {new_fw.decode()} "
          f"({patched} occurrence(s))")
    print(f"wrote {args.out}: {len(template)} bytes, "
          f"{len(regions)} regions filled with a {len(dtb)}-byte DTB")


if __name__ == "__main__":
    main()
