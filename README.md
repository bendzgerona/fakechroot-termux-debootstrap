# fakechroot-termux-debootstrap

Termux glibc `fakechroot` + `fakehardlink` + `fakeroot` environment and helper scripts for bootstrapping Debian (`sid` / `arm64`) into `$HOME/debian-dynamic` (next to `$HOME/debian-static`) without `proot`.

## Files

- [`etc/fakechroot/debian-dynamic.env`](etc/fakechroot/debian-dynamic.env) — `fakechroot -e debian-dynamic` profile combining:
  - Termux glibc `FAKECHROOT_ELFLOADER` (`$PREFIX/glibc/lib/ld-linux-aarch64.so.1`) + `--argv0`
  - `libfakehardlink.so` chained into `fakechroot_lib` (so `fakechroot` doesn't clobber `LD_PRELOAD`)
  - `debootstrap.env` + `arm64-gnu.env` `FAKECHROOT_CMD_SUBST` entries (`chroot`, `ldconfig`, `devfs`, `insserv`, `ischroot`, `mkfifo`, `systemctl`, `mount`, `systemd.postinst`)
  - `FAKECHROOT_AF_UNIX_PATH=/tmp` and scoped `FAKECHROOT_EXCLUDE_PATH`
- [`bootstrap.sh`](bootstrap.sh) — installs `debian-dynamic.env` into `$PREFIX/glibc/etc/fakechroot/` and runs `debootstrap --variant=fakechroot --arch=arm64 sid`
- [`enter.sh`](enter.sh) — enters the bootstrapped rootfs via `fakeroot fakechroot -e debian-dynamic chroot`
- [`Dockerfile`](Dockerfile) — companion `debian:sid-slim` OCI recipe for `pd build` with `APT::Sandbox::User "root";`
- [`workflow/lightflow.yaml`](workflow/lightflow.yaml) + [`workflow/actions.py`](workflow/actions.py) — Google Lightflow DAG (`check_prereqs` → `install_fakechroot_env` → `run_debootstrap` → `verify_rootfs`) for deterministic agent execution
- [`workflow/workflow.json`](workflow/workflow.json) + [`workflow/workflow.py`](workflow/workflow.py) — Antigravity `run_workflow` entry script sharing the same `workflow/actions.py` stages

## Usage

### Shell

```bash
# Bootstrap Debian sid arm64 into $HOME/debian-dynamic
./bootstrap.sh "$HOME/debian-dynamic"

# Enter the rootfs
./enter.sh "$HOME/debian-dynamic"
```

### Lightflow (agent / CLI)

```bash
# Dry-run validation
lightflow run workflow/lightflow.yaml --input '{"dry_run": true}'

# Full bootstrap into $HOME/debian-dynamic
lightflow run workflow/lightflow.yaml --input '{"suite": "sid", "arch": "arm64"}'
```

Override defaults with `SUITE`, `ARCH`, or `MIRROR`:

```bash
SUITE=trixie ./bootstrap.sh "$HOME/debian-dynamic"
```
