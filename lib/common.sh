#!/bin/sh
# Shared POSIX sh helpers for fakechroot-termux-debootstrap

init_paths() {
  PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
  GLIBC_PREFIX="${PREFIX}/glibc"
  ENGINE="${ENGINE:-fakechroot}"
  SUITE="${SUITE:-sid}"
  ARCH="${ARCH:-arm64}"
  MIRROR="${MIRROR:-http://deb.debian.org/debian}"
  NAME="${NAME:-}"
  TARGET="${TARGET:-}"
}

finalize_defaults() {
  NAME="${NAME:-debian-${SUITE}}"
  TARGET="${TARGET:-${HOME}/${NAME}}"
}

normalize_engine() {
  case "$1" in
    fakechroot|fakechroot-ng) echo "fakechroot" ;;
    proot|pd)                 echo "proot" ;;
    *)
      echo "Unsupported engine: $1 (use 'fakechroot' or 'proot')" >&2
      return 2
      ;;
  esac
}
