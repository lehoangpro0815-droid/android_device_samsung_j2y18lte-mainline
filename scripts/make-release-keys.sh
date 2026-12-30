#!/bin/bash
# Create the private keys that sign our LineageOS builds, as described in
# https://wiki.lineageos.org/signing_builds
#
# Usage: make-release-keys.sh [lineage tree]     (default: the one this script is in)
#
# This is the recommended method of the guide, the template in lineage/scripts/
# lineage-priv-template, plus what the template leaves out:
# - certificates for the hardware APEX modules of the mainline stack
# - keys for the file system in each APEX. Without them the build silently uses the public
#   ones from the source tree.
#
# The keys go to vendor/lineage-priv/keys in the LineageOS tree and the build uses them by
# itself. No repository contains this directory. Keep a backup of it: without the keys, no
# update can be installed over a published build. The keys have no password. Never publish them.
#
# Existing keys are kept, so run it again when an update adds a new APEX to the template.
set -euo pipefail
umask 077
LINEAGE="$(realpath "${1:-$(dirname "$(realpath "$0")")/../../../..}")"
TEMPLATE="$LINEAGE/lineage/scripts/lineage-priv-template"
KEYS="$LINEAGE/vendor/lineage-priv/keys"
# Visible in every app of a published build
SUBJECT="/O=LineageOS unofficial/OU=j2y18lte/CN=Android"

# APEX modules that the template doesn't have
EXTRA="
com.android.hardware.audio.mainline
com.android.hardware.graphics.allocator.minigbm_upstream
com.android.hardware.graphics.composer.drm_hwcomposer_upstream
com.android.hardware.keymint.rust_nonsecure
com.android.hardware.memtrack
com.android.hardware.usb.gadget.mainline
com.android.hardware.wpa_supplicant"
# File system keys that several hardware APEX modules share
SHARED="com.android.hardware com.google.cf.apex"

[ -f "$TEMPLATE/keys.sh" ] || { echo "$LINEAGE has no lineage-priv-template"; exit 1; }
mkdir -p "$KEYS"
cd "$KEYS"
for f in README.md check_keys.py keys.mk keys.sh make_key.sh requirements.txt; do
    cp "$TEMPLATE/$f" .
done
for e in pk8 x509.pem; do ln -sf testkey.$e releasekey.$e; done
sed -i "s|'/C=US.*'|'$SUBJECT'|" make_key.sh
grep -qF "'$SUBJECT'" make_key.sh || { echo "make_key.sh has changed, the subject was not set"; exit 1; }

{
    echo
    echo "# Added by make-release-keys.sh"
    echo "PRODUCT_CERTIFICATE_OVERRIDES += \\"
    for k in $EXTRA; do echo "    $k:$k.certificate.override \\"; done
    echo
} >> keys.mk

# Fails for keys that exist already; the check below finds keys that are really missing
./keys.sh 2>&1 | grep -E "^creating" || true

# The keys for the file systems
payload() { # name, private key in DER format
    [ -f "$1.pem" ] || openssl pkcs8 -in "$2" -inform DER -nocrypt -out "$1.pem"
    [ -f "$1.avbpubkey" ] || python3 "$LINEAGE/external/avb/avbtool.py" extract_public_key \
        --key "$1.pem" --output "$1.avbpubkey"
}
for k in $(grep -oE "[^ ]+:[^ ]+\.certificate\.override" keys.mk); do
    # Only APEX modules, whose certificate has their own name
    [ "${k%%:*}.certificate.override" = "${k#*:}" ] && payload "${k%%:*}" "${k#*:}.pk8"
done
for k in $SHARED; do
    [ -f "$k.pk8" ] || ./make_key.sh "$k" 4096
    payload "$k" "$k.pk8"
done

for k in testkey $(grep -oE ":[^ ]+\.override" keys.mk | cut -c2- | sort -u); do
    for e in pk8 x509.pem; do [ -s "$k.$e" ] || { echo "MISSING $k.$e"; exit 1; }; done
done
echo "Keys are in $KEYS. Back them up."
