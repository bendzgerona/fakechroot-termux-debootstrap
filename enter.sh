#!/bin/sh
set -eu

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
GLIBC_PREFIX="${PREFIX}/glibc"

ENGINE="${ENGINE:-fakechroot}"
TARGET="${TARGET:-${HOME}/debian-dynamic}"
CONTAINER="${CONTAINER:-debian-dynamic}"

usage() {
  cat <<'EOF'
Usage: ./enter.sh [OPTIONS] [-- COMMAND...]
       ./enter.sh ai [AI_OPTIONS] [QUESTION...]

Enter the Debian arm64 glibc environment using either engine:
  fakechroot  Termux glibc fakeroot + fakechroot -e debian-dynamic chroot <TARGET>
  proot       proot-distro (`pd login <CONTAINER>`)

Subcommands:
  ai          Guided walkthrough via Kilo Gateway (default model: kilo-auto/free)

Options:
  -e, --engine <fakechroot|proot>  Execution engine (default: fakechroot; or $ENGINE)
  -t, --target <dir>               Rootfs path for fakechroot (default: $HOME/debian-dynamic)
  -n, --name <container>           Container name for proot (default: debian-dynamic)
  -h, --help                       Show this help page and exit

Examples:
  ./enter.sh                                               # interactive shell via fakechroot
  ./enter.sh --engine proot                                # interactive shell via pd login
  ./enter.sh -e proot -- bash -c 'apt-get download gawk'   # fetch Debian arm64 .deb via proot
  ./enter.sh -e fakechroot -- /bin/bash -c 'uname -m'      # run command via fakechroot
  ./enter.sh ai                                            # interactive Kilo AI walkthrough
EOF
}

if [ "${1:-}" = "ai" ]; then
  shift
  exec python3 "${SCRIPT_DIR}/bin/ai-guide.py" "$@"
fi

while [ $# -gt 0 ]; do
  case "$1" in
    -e|--engine) ENGINE="${2:?missing value for $1}"; shift 2 ;;
    -t|--target) TARGET="${2:?missing value for $1}"; shift 2 ;;
    -n|--name)   CONTAINER="${2:?missing value for $1}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    --)          shift; break ;;
    -*)          echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *)           break ;;
  esac
done

case "$ENGINE" in
  fakechroot|fakechroot-ng)
    if [ $# -eq 0 ]; then
      set -- /bin/bash
    fi
    exec env -u LD_PRELOAD -u LD_LIBRARY_PATH \
      PATH="${GLIBC_PREFIX}/bin:${PATH}" \
      fakeroot fakechroot -e debian-dynamic \
      chroot "${TARGET}" "$@"
    ;;
  proot|pd)
    if [ $# -eq 0 ]; then
      exec pd login "${CONTAINER}"
    fi
    exec pd login "${CONTAINER}" -- "$@"
    ;;
  *)
    echo "Unsupported engine: ${ENGINE} (use 'fakechroot' or 'proot')" >&2
    exit 2
    ;;
esac
