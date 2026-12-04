#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Yubo Wu and the anmacgamer contributors
# Downloads Sparkle (https://sparkle-project.org, MIT licence), the framework that lets anmacgamer.app update itself,
# checks it against the SHA-256 below, and unpacks it into deps/macos/Sparkle (not in git):
#   deps/macos/Sparkle/Sparkle.framework     linked into the app by src/app/CMakeLists.txt
#   deps/macos/Sparkle/bin/generate_keys     makes the EdDSA key pair (once; the private key stays in the keychain)
#   deps/macos/Sparkle/bin/generate_appcast  writes appcast.xml and the delta updates (docs/releasing-updates.md)
#
#   tools/fetch_sparkle.sh
#
# Without it the app still builds, with "Check for Updates…" left out.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
VERSION=2.10.1
SHA256=1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27
URL="https://github.com/sparkle-project/Sparkle/releases/download/$VERSION/Sparkle-$VERSION.tar.xz"
DEST="$ROOT/deps/macos/Sparkle"
ARCHIVE="$ROOT/deps/macos/src/Sparkle-$VERSION.tar.xz"

if [[ -f "$DEST/VERSION" && "$(cat "$DEST/VERSION")" == "$VERSION" ]]; then
    echo "Sparkle $VERSION is already in $DEST"
    exit 0
fi

mkdir -p "$(dirname "$ARCHIVE")"
if [[ ! -f "$ARCHIVE" ]]; then
    curl --fail --location --proto '=https' --output "$ARCHIVE.part" "$URL"
    mv "$ARCHIVE.part" "$ARCHIVE"
fi
SUM=$(shasum -a 256 "$ARCHIVE" | cut -d' ' -f1)
[[ "$SUM" == "$SHA256" ]] || { echo "$ARCHIVE: checksum $SUM, expected $SHA256" >&2; exit 1; }

rm -rf "$DEST"
mkdir -p "$DEST"
tar -xJf "$ARCHIVE" -C "$DEST"
[[ -d "$DEST/Sparkle.framework" && -x "$DEST/bin/generate_appcast" ]] || { echo "unexpected archive layout" >&2; exit 1; }
echo "$VERSION" > "$DEST/VERSION"
echo "Sparkle $VERSION in $DEST"
