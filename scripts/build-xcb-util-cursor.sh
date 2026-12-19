#!/usr/bin/env bash
#
# Build libxcb-cursor (xcb-util-cursor) as a static library and install it
# into the given prefix (the Qt install prefix).
#
# Usage:
#
#   build-xcb-util-cursor.sh <prefix>
#
# The Qt xcb platform plugin requires libxcb-cursor, which is missing from many
# Linux installations (it is not installed by default on many distributions,
# and on RHEL 8 and its derivatives it is only available from EPEL). Linking
# it statically into executables avoids this runtime dependency. Its own
# dependencies (libxcb-render, libxcb-render-util, libxcb-image) are already
# required by the xcb platform plugin.
#
# The header, the static library and a relocatable pkg-config file are
# installed. build-qt6.sh makes the Qt CMake package use this library.
#
set -euo pipefail

version=0.1.6
sha256=fdeb8bd127873519be5cc70dcd0d3b5d33b667877200f9925a59fdcad8f7a933

prefix=$(mkdir -p "$1" && cd "$1" && pwd)
work_dir=${QT_WORK_DIR:-$PWD/_work}/xcb-util-cursor
archive=xcb-util-cursor-$version.tar.xz

mkdir -p "$work_dir"
cd "$work_dir"
curl -fsSL --retry 5 -o "$archive" "https://xorg.freedesktop.org/archive/individual/lib/$archive"
echo "$sha256  $archive" | sha256sum -c -
tar -xf "$archive"
cd "xcb-util-cursor-$version"

# Position-independent code, so that the library can be linked into
# position-independent executables.
./configure \
  --prefix="$prefix" \
  --libdir="$prefix/lib" \
  --includedir="$prefix/include" \
  --enable-static \
  --disable-shared \
  CFLAGS="-O2 -fPIC"
make -j"$(nproc)"
make install

# Make the pkg-config file relocatable along with the Qt install directory.
pc_file=$prefix/lib/pkgconfig/xcb-cursor.pc
sed -i \
  -e "s|^prefix=.*|prefix=\${pcfiledir}/../..|" \
  -e "/^prefix=/!s|$prefix|\${prefix}|g" \
  "$pc_file"
cat "$pc_file"
rm -f "$prefix/lib/libxcb-cursor.la"
