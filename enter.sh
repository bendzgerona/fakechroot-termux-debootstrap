#!/usr/bin/env bash
set -euo pipefail

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
GLIBC_PREFIX="${PREFIX}/glibc"
TARGET="${1:-${HOME}/debian-dynamic}"
shift || true

exec env -u LD_PRELOAD -u LD_LIBRARY_PATH \
  PATH="${GLIBC_PREFIX}/bin:${PATH}" \
  fakeroot fakechroot -e debian-dynamic \
  chroot "${TARGET}" "${@:-/bin/bash}"
