# fakechroot-termux-debootstrap

Bootstrap and run a Debian (`sid` / `arm64`) glibc environment on Termux with a single engine toggle: **`fakechroot`** (Termux glibc `fakechroot` + `fakehardlink` + `fakeroot` + `debootstrap`, zero `ptrace`) or **`proot`** (`pd build` / `pd login`, Android seccomp-safe).

## Engine Toggle Cheat Sheet

| Engine | Bootstrap | Enter | Notes |
|---|---|---|---|
| `fakechroot` (`fakechroot-ng`) | `./bootstrap.sh -e fakechroot` | `./enter.sh -e fakechroot` | Uses `etc/fakechroot/debian-dynamic.env`, chains `libfakehardlink.so`, targets `$HOME/debian-dynamic` (next to `$HOME/debian-static`) |
| `proot` (`pd`) | `./bootstrap.sh -e proot` | `./enter.sh -e proot` | Builds `./Dockerfile` (`debian:sid-slim` + `APT::Sandbox::User "root";`) as `debian-dynamic`, fetches Debian `arm64` `.deb`s cleanly as `root` |

Run `./bootstrap.sh --help` or `./enter.sh --help` for the full CLI help page.

## Files

- [`etc/fakechroot/debian-dynamic.env`](etc/fakechroot/debian-dynamic.env) — `fakechroot -e debian-dynamic` profile (`FAKECHROOT_ELFLOADER`, `libfakehardlink.so` chained into `fakechroot_lib`, `debootstrap` + `arm64-gnu` `FAKECHROOT_CMD_SUBST`, `FAKECHROOT_AF_UNIX_PATH=/tmp`)
- [`bootstrap.sh`](bootstrap.sh) — engine-aware bootstrapper (`--engine fakechroot|proot`, `--help`)
- [`enter.sh`](enter.sh) — engine-aware shell/command runner (`--engine fakechroot|proot`, `--help`)
- [`Dockerfile`](Dockerfile) — `debian:sid-slim` OCI recipe for `pd build` with `APT::Sandbox::User "root";`
- [`bin/ai-guide.py`](bin/ai-guide.py) — zero-dependency (`urllib`) Kilo Gateway walkthrough (`./bootstrap.sh ai` / `./enter.sh ai`, default model: `kilo-auto/free`)
- [`workflow/lightflow.yaml`](workflow/lightflow.yaml) + [`workflow/actions.py`](workflow/actions.py) — Google Lightflow DAG (`check_prereqs` → `install_fakechroot_env` → `run_debootstrap` → `verify_rootfs`) supporting `engine: fakechroot|proot`
- [`workflow/workflow.json`](workflow/workflow.json) + [`workflow/workflow.py`](workflow/workflow.py) — Antigravity `run_workflow` entrypoint sharing `workflow/actions.py`

## Usage

### CLI

```bash
# Show help pages
./bootstrap.sh --help
./enter.sh --help

# Engine 1: fakechroot + fakehardlink + debootstrap -> $HOME/debian-dynamic
./bootstrap.sh -e fakechroot
./enter.sh -e fakechroot

# Engine 2: proot (pd build) -> debian-dynamic container
./bootstrap.sh -e proot
./enter.sh -e proot -- bash -c 'apt-get update && apt-get download gawk gzip'

# AI Walkthrough (Kilo Gateway, default model: kilo-auto/free, no API key required)
./bootstrap.sh ai
./bootstrap.sh ai "how do I download debian arm64 gawk?"
```

### Lightflow (bundled runner in `./bin/lightflow`)

```bash
# Dry-run with either engine
./bin/lightflow start --lightflow=workflow/lightflow.yaml --log_id=dry-fc \
  --payload='{"inputs":{"engine":"fakechroot","dry_run":true}}'
./bin/lightflow start --lightflow=workflow/lightflow.yaml --log_id=dry-pr \
  --payload='{"inputs":{"engine":"proot","dry_run":true}}'

# Run full bootstrap
./bin/lightflow start --lightflow=workflow/lightflow.yaml --log_id=deb-sid \
  --payload='{"inputs":{"engine":"fakechroot","suite":"sid","arch":"arm64"}}'
```
