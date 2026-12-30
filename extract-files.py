#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Usage: ./extract-files.py DIR, where DIR holds the stock vendor image
# extracted from the J2 Pro (SM-J250F/G) stock firmware:
#
#   lz4 -dc vendor.img.ext4.lz4 > sparse.img
#   simg2img sparse.img DIR/vendor.img
#
# Use a temporary DIR: the image in it is deleted after unpacking.
#

from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)

module = ExtractUtilsModule(
    'j2y18lte',
    'samsung',
)

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
