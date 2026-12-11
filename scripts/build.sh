#!/bin/bash
# Build the patched winegstreamer.dll (x86_64 PE) from the CrossOver 26.3 Wine source.
#
# Usage: scripts/build.sh <path-to-crossover-wine-source.tar.xz | extracted-source-dir>
#
# Tested on Ubuntu 24.04 with: gcc-mingw-w64-x86-64 flex bison
#   libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev
# (GStreamer headers are only needed so configure enables winegstreamer; the
#  PE DLL built here does not link against them.)
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:?usage: $0 <wine source tarball or directory>}"
WORK="$REPO/build"

if [ -f "$SRC" ]; then
    rm -rf "$WORK" && mkdir -p "$WORK"
    tar -xf "$SRC" -C "$WORK"
    SRC="$(find "$WORK" -maxdepth 2 -name configure -path '*' -printf '%h\n' | head -1)"
fi
[ -f "$SRC/dlls/winegstreamer/video_decoder.c" ] || { echo "Not a Wine source tree: $SRC"; exit 1; }

cd "$SRC"
patch -p1 --forward < "$REPO/patches/0001-winegstreamer-fix-looping-video-on-macOS.patch"

./configure --enable-archs=x86_64 --disable-tests \
    --without-x --without-freetype --without-wayland --without-vulkan --without-opengl \
    --without-alsa --without-pulse --without-cups --without-sane --without-krb5 \
    --without-gssapi --without-netapi --without-pcap --without-usb --without-v4l2 \
    --without-sdl --without-capi --without-dbus --without-gnutls --without-unwind \
    --without-udev --without-oss --without-gphoto --without-fontconfig --without-xinerama

make -j"$(nproc)" dlls/winegstreamer/x86_64-windows/winegstreamer.dll

mkdir -p "$REPO/dist"
x86_64-w64-mingw32-strip --strip-debug -o "$REPO/dist/winegstreamer.dll" \
    dlls/winegstreamer/x86_64-windows/winegstreamer.dll
(cd "$REPO/dist" && sha256sum winegstreamer.dll | tee SHA256SUMS)
