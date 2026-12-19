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
sha256=eae38b2dfc5c529a886e507ef576b12d2a20aa1f149608e4853af760f31be60b

prefix=$(mkdir -p "$1" && cd "$1" && pwd)
work_dir=${QT_WORK_DIR:-$PWD/_work}/xcb-util-cursor
archive=xcb-util-cursor-$version.tar.gz

# xorg.freedesktop.org is sometimes unreachable. Debian's source archive is
# the same file as the upstream .tar.gz (the xorg mirrors lag behind).
urls=(
  "https://xorg.freedesktop.org/archive/individual/lib/$archive"
  "https://deb.debian.org/debian/pool/main/x/xcb-util-cursor/xcb-util-cursor_$version.orig.tar.gz"
)

mkdir -p "$work_dir"
cd "$work_dir"
downloaded=false
for attempt in 1 2 3; do
  for url in "${urls[@]}"; do
    echo "Downloading $url"
    rm -f "$archive"
    if curl -fsSL --connect-timeout 30 --max-time 300 -o "$archive" "$url" \
      && echo "$sha256  $archive" | sha256sum -c -; then
      downloaded=true
      break 2
    fi
    echo "Download from $url failed"
  done
  sleep 30
done
if [[ "$downloaded" != true ]]; then
  echo "Failed to download $archive" >&2
  exit 1
fi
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
