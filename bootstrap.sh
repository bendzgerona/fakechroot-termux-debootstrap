#!/bin/sh
set -eu

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
GLIBC_PREFIX="${PREFIX}/glibc"

ENGINE="${ENGINE:-fakechroot}"
SUITE="${SUITE:-sid}"
ARCH="${ARCH:-arm64}"
MIRROR="${MIRROR:-http://deb.debian.org/debian}"
TARGET="${TARGET:-${HOME}/debian-dynamic}"
CONTAINER="${CONTAINER:-debian-dynamic}"

usage() {
  cat <<'EOF'
Usage: ./bootstrap.sh [OPTIONS] [TARGET]
       ./bootstrap.sh ai [AI_OPTIONS] [QUESTION...]

Bootstrap a Debian arm64 glibc rootfs on Termux, toggling between engines:
  fakechroot  Termux glibc fakechroot + fakehardlink + fakeroot + debootstrap (no ptrace)
  proot       proot-distro (`pd build`) OCI image from ./Dockerfile (seccomp-safe)

Subcommands:
  ai          Guided walkthrough via Kilo Gateway (default model: kilo-auto/free)

Options:
  -e, --engine <fakechroot|proot>  Execution engine (default: fakechroot; or $ENGINE)
  -s, --suite <suite>              Debian suite for debootstrap (default: sid; or $SUITE)
  -a, --arch <arch>                Debian arch for debootstrap (default: arm64; or $ARCH)
  -m, --mirror <url>               Debian mirror URL (default: http://deb.debian.org/debian)
  -n, --name <container>           Container name for proot engine (default: debian-dynamic)
  -h, --help                       Show this help page and exit

Positional:
  TARGET                           Rootfs directory for fakechroot (default: $HOME/debian-dynamic)

Examples:
  ./bootstrap.sh                                      # fakechroot + debootstrap sid -> ~/debian-dynamic
  ./bootstrap.sh --engine fakechroot -s trixie        # fakechroot + debootstrap trixie
  ./bootstrap.sh --engine proot --name debian-dynamic # pd build ./Dockerfile -> pd container
  ./bootstrap.sh ai                                   # interactive Kilo AI walkthrough
  ./bootstrap.sh ai "how do I download debian gawk?"  # one-shot Kilo AI answer
EOF
}

if [ "${1:-}" = "ai" ]; then
  shift
  exec python3 "${SCRIPT_DIR}/bin/ai-guide.py" "$@"
fi

while [ $# -gt 0 ]; do
  case "$1" in
    -e|--engine) ENGINE="${2:?missing value for $1}"; shift 2 ;;
    -s|--suite)  SUITE="${2:?missing value for $1}"; shift 2 ;;
    -a|--arch)   ARCH="${2:?missing value for $1}"; shift 2 ;;
    -m|--mirror) MIRROR="${2:?missing value for $1}"; shift 2 ;;
    -n|--name)   CONTAINER="${2:?missing value for $1}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    --)          shift; break ;;
    -*)          echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *)           TARGET="$1"; shift ;;
  esac
done

case "$ENGINE" in
  fakechroot|fakechroot-ng)
    install -d -m 700 "${GLIBC_PREFIX}/etc/fakechroot"
    install -m 600 "${SCRIPT_DIR}/etc/fakechroot/debian-dynamic.env" \
      "${GLIBC_PREFIX}/etc/fakechroot/debian-dynamic.env"

    exec env -u LD_PRELOAD -u LD_LIBRARY_PATH \
      PATH="${GLIBC_PREFIX}/bin:${PATH}" \
      fakeroot fakechroot -e debian-dynamic \
      debootstrap --variant=fakechroot --arch="${ARCH}" "${SUITE}" "${TARGET}" "${MIRROR}"
    ;;
  proot|pd)
    exec pd build -t "${CONTAINER}:latest" --install-as "${CONTAINER}" "${SCRIPT_DIR}"
    ;;
  *)
    echo "Unsupported engine: ${ENGINE} (use 'fakechroot' or 'proot')" >&2
    exit 2
    ;;
esac
