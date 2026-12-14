#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
GLIBC_PREFIX="${PREFIX}/glibc"

SUITE="${SUITE:-sid}"
ARCH="${ARCH:-arm64}"
MIRROR="${MIRROR:-http://deb.debian.org/debian}"
TARGET="${1:-${HOME}/debian-dynamic}"

install -d -m 700 "${GLIBC_PREFIX}/etc/fakechroot"
install -m 600 "${SCRIPT_DIR}/etc/fakechroot/debian-dynamic.env" \
  "${GLIBC_PREFIX}/etc/fakechroot/debian-dynamic.env"

exec env -u LD_PRELOAD -u LD_LIBRARY_PATH \
  PATH="${GLIBC_PREFIX}/bin:${PATH}" \
  fakeroot fakechroot -e debian-dynamic \
  debootstrap --variant=fakechroot --arch="${ARCH}" "${SUITE}" "${TARGET}" "${MIRROR}"
