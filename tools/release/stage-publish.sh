#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# stage-publish.sh -- put everything the v0.1 GitHub release needs in one new folder (A-252).
#
# The frozen set (release-v0.1-n57) is only read. Two source archives are added that its source tar doesn't hold:
# the 7.4 kernel (built outside Buildroot by scripts/build-alt-kernel.sh, so `make legal-info` never saw it) and
# Buildroot itself. The image contains that kernel, so its source has to be published beside it.
#
# usage: stage-publish.sh FROZEN_DIR NEW_DIR [DIR_WITH_ARCHIVES]
#   DIR_WITH_ARCHIVES may already hold linux-7.4.tar.xz or buildroot-2026.02.3.tar.xz; what's missing is downloaded.
# NEW_DIR must not exist yet. Every file is checked against the hashes below; any mismatch stops the script.
set -euo pipefail
FROZEN=${1:?usage: stage-publish.sh FROZEN_DIR NEW_DIR [DIR_WITH_ARCHIVES]}
NEW=${2:?usage: stage-publish.sh FROZEN_DIR NEW_DIR [DIR_WITH_ARCHIVES]}
HAVE=${3:-}
[ ! -e "$NEW" ] || { echo "stage-publish: $NEW already exists; choose a new folder" >&2; exit 1; }

# Hashes: the first three from the frozen SHA256SUMS (N57); linux-7.4 from kernel.org's sha256sums.asc; Buildroot
# from buildroot-2026.02.3.tar.xz.sign.
SUMS='21f14ad9f317b043ded83249de3daee8add822ee8fd1d4e48e98bc0efd21def4  xweetx-v0.1-xo1-sd.img.xz
50349fb65a525e6f9ac314eb2632efabd27b7186f60fc142f679462a05154f76  xweetx-v0.1-source.tar
8825c2a63510f31d75159ddad2c21edfb471d8552a664e522dcb49571b2b28e5  sbom.json
59e4a4492710120c2bbbb4308a230137d40e5c3addfda656ef443153f02c5db6  linux-7.4.tar.xz
5a59e7501b0b4ec52c41f4bfa79412320e0b37eae5f719605a258e8d0c6fc7fb  buildroot-2026.02.3.tar.xz'

mkdir -p "$NEW"
for f in xweetx-v0.1-xo1-sd.img.xz xweetx-v0.1-source.tar sbom.json; do cp "$FROZEN/$f" "$NEW/$f"; done
fetch() { # fetch FILE URL
  if [ -n "$HAVE" ] && [ -f "$HAVE/$1" ]; then cp "$HAVE/$1" "$NEW/$1"; else wget -q -O "$NEW/$1" "$2"; fi
}
fetch linux-7.4.tar.xz https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.4.tar.xz
fetch buildroot-2026.02.3.tar.xz https://buildroot.org/downloads/buildroot-2026.02.3.tar.xz
cd "$NEW"
printf '%s\n' "$SUMS" > SHA256SUMS
sha256sum -c SHA256SUMS
ls -l
echo "stage-publish: all 5 files OK. Upload these 5 and SHA256SUMS."
