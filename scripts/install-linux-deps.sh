#!/usr/bin/env bash
#
# Install the packages needed to build static qtbase (including the xcb
# platform plugin) in a manylinux_2_28 (AlmaLinux 8) container.
#
# libxcb-cursor is not installed from a package: build-qt6.sh builds it as a
# static library (see build-xcb-util-cursor.sh). Qt is built without
# fontconfig and uses its bundled FreeType.
#
set -euo pipefail

# No package is needed from EPEL, whose mirrors are often unreachable or
# mid-sync, so do not use it (the manylinux image enables it).
for attempt in 1 2 3; do
  if dnf install -y --setopt=retries=10 --disablerepo='epel*' \
  libX11-devel \
  libXext-devel \
  libXrender-devel \
  libxcb-devel \
  libxkbcommon-devel \
  libxkbcommon-x11-devel \
  xcb-util-devel \
  xcb-util-image-devel \
  xcb-util-keysyms-devel \
  xcb-util-renderutil-devel \
  xcb-util-wm-devel \
  xz; then
    break
  fi
  if [[ $attempt -eq 3 ]]; then
    exit 1
  fi
  echo "dnf install failed (attempt $attempt), retrying"
  dnf clean metadata
  sleep 30
done

command -v ninja > /dev/null || pipx install ninja
