#!/bin/sh
set -eu

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "${SCRIPT_DIR}/lib/common.sh"
init_paths

usage() {
  cat <<'EOF'
Usage: ./bootstrap.sh [OPTIONS] [TARGET]
       ./bootstrap.sh ai [AI_OPTIONS] [QUESTION...]

Run ./build.sh then bootstrap/install the Debian arm64 glibc environment:
  fakechroot  Termux glibc fakechroot + fakehardlink + fakeroot + debootstrap (no ptrace)
  proot       proot-distro (`pd build` + `pd install`) from ./Dockerfile (seccomp-safe)

Subcommands:
  ai          Guided walkthrough via Kilo Gateway (default model: kilo-auto/free)

Options:
  -e, --engine <fakechroot|proot>  Execution engine (default: fakechroot; or $ENGINE)
  -s, --suite <suite>              Debian suite: sid, trixie, bookworm, etc. (default: sid; or $SUITE)
  -a, --arch <arch>                Debian arch (default: arm64; or $ARCH)
  -m, --mirror <url>               Debian mirror URL (default: http://deb.debian.org/debian)
  -n, --name <name>                Container/dir name (default: debian-<suite>; or $NAME)
  -h, --help                       Show this help page and exit

Positional:
  TARGET                           Rootfs directory for fakechroot (default: $HOME/<name>)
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
    -n|--name)   NAME="${2:?missing value for $1}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    --)          shift; break ;;
    -*)          echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *)           TARGET="$1"; shift ;;
  esac
done

finalize_defaults
ENGINE="$(normalize_engine "$ENGINE")"

"${SCRIPT_DIR}/build.sh" -e "${ENGINE}" -s "${SUITE}" -n "${NAME}"

case "$ENGINE" in
  fakechroot)
    exec env -u LD_PRELOAD -u LD_LIBRARY_PATH \
      PATH="${GLIBC_PREFIX}/bin:${PATH}" \
      fakeroot fakechroot -e debian-dynamic \
      debootstrap --variant=fakechroot --arch="${ARCH}" "${SUITE}" "${TARGET}" "${MIRROR}"
    ;;
  proot)
    exec pd install --override-alias "${NAME}" "${NAME}:latest"
    ;;
esac
