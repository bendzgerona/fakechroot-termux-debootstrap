#!/bin/sh
set -eu

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "${SCRIPT_DIR}/lib/common.sh"
init_paths
OUTPUT_TAR=""

usage() {
  cat <<'EOF'
Usage: ./build.sh [OPTIONS]

Build / prepare artifacts for the selected engine before bootstrap:
  fakechroot  Verify glibc fakechroot/fakehardlink/fakeroot/debootstrap and install debian-dynamic.env
  proot       Build the parameterized OCI image (`pd build --build-arg SUITE=<suite> -t <name>:latest .`)

Options:
  -e, --engine <fakechroot|proot>  Execution engine (default: fakechroot; or $ENGINE)
  -s, --suite <suite>              Debian suite (default: sid; or $SUITE)
  -n, --name <name>                Image/profile name (default: debian-<suite>; or $NAME)
  -o, --output <file.tar>          Optional OCI tarball output path (proot engine only)
  -h, --help                       Show this help page and exit

Examples:
  ./build.sh -e fakechroot -s trixie -n debian-trixie
  ./build.sh -e proot -s sid -n debian-dynamic
  ./build.sh -e proot -s bookworm -n deb-bookworm -o /tmp/deb-bookworm.tar
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -e|--engine) ENGINE="${2:?missing value for $1}"; shift 2 ;;
    -s|--suite)  SUITE="${2:?missing value for $1}"; shift 2 ;;
    -n|--name)   NAME="${2:?missing value for $1}"; shift 2 ;;
    -o|--output) OUTPUT_TAR="${2:?missing value for $1}"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    *)           echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

finalize_defaults
ENGINE="$(normalize_engine "$ENGINE")"

case "$ENGINE" in
  fakechroot)
    for req in \
      "${GLIBC_PREFIX}/bin/fakechroot" \
      "${GLIBC_PREFIX}/bin/fakeroot" \
      "${GLIBC_PREFIX}/lib/libfakehardlink.so" \
      "${GLIBC_PREFIX}/lib/ld-linux-aarch64.so.1" \
      "${PREFIX}/bin/debootstrap"; do
      if [ ! -e "$req" ]; then
        echo "Missing prerequisite: $req" >&2
        exit 1
      fi
    done
    install -d -m 700 "${GLIBC_PREFIX}/etc/fakechroot"
    install -m 600 "${SCRIPT_DIR}/etc/fakechroot/debian-dynamic.env" \
      "${GLIBC_PREFIX}/etc/fakechroot/debian-dynamic.env"
    echo "Built fakechroot env: ${GLIBC_PREFIX}/etc/fakechroot/debian-dynamic.env (target=${TARGET})"
    ;;
  proot)
    if [ -n "$OUTPUT_TAR" ]; then
      exec pd build --build-arg "SUITE=${SUITE}" -t "${NAME}:latest" -o "${OUTPUT_TAR}" "${SCRIPT_DIR}"
    fi
    exec pd build --build-arg "SUITE=${SUITE}" -t "${NAME}:latest" "${SCRIPT_DIR}"
    ;;
esac
