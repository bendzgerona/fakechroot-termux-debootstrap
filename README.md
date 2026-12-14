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

## Usage

```bash
# Bootstrap Debian sid arm64 into $HOME/debian-dynamic
./bootstrap.sh "$HOME/debian-dynamic"

# Enter the rootfs
./enter.sh "$HOME/debian-dynamic"
```

Override defaults with `SUITE`, `ARCH`, or `MIRROR`:

```bash
SUITE=trixie ./bootstrap.sh "$HOME/debian-dynamic"
```
