#!/bin/sh
set -eu

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "${SCRIPT_DIR}/lib/common.sh"
init_paths

usage() {
  cat <<'EOF'
Usage: ./enter.sh [OPTIONS] [-- COMMAND...]
       ./enter.sh ai [AI_OPTIONS] [QUESTION...]

Enter the Debian arm64 glibc environment using either engine:
  fakechroot  Termux glibc fakeroot + fakechroot -e debian-dynamic chroot <TARGET>
  proot       proot-distro (`pd login <NAME>`)

Subcommands:
  ai          Guided walkthrough via Kilo Gateway (default model: kilo-auto/free)

Options:
  -e, --engine <fakechroot|proot>  Execution engine (default: fakechroot; or $ENGINE)
  -s, --suite <suite>              Debian suite for default name (default: sid; or $SUITE)
  -t, --target <dir>               Rootfs path for fakechroot (default: $HOME/<name>)
  -n, --name <name>                Container/dir name (default: debian-<suite>; or $NAME)
  -h, --help                       Show this help page and exit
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
    -t|--target) TARGET="${2:?missing value for $1}"; shift 2 ;;
    -n|--name)   NAME="${2:?missing value for $1}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    --)          shift; break ;;
    -*)          echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    *)           break ;;
  esac
done

finalize_defaults
ENGINE="$(normalize_engine "$ENGINE")"

case "$ENGINE" in
  fakechroot)
    if [ $# -eq 0 ]; then
      set -- /bin/bash
    fi
    exec env -u LD_PRELOAD -u LD_LIBRARY_PATH \
      PATH="${GLIBC_PREFIX}/bin:${PATH}" \
      fakeroot fakechroot -e debian-dynamic \
      chroot "${TARGET}" "$@"
    ;;
  proot)
    if [ $# -eq 0 ]; then
      exec pd login "${NAME}"
    fi
    exec pd login "${NAME}" -- "$@"
    ;;
esac
