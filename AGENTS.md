# fakechroot-termux-debootstrap — Agent Rules

Read this and `README.md` before doing anything. Stay sharp and stay in scope.

## Scope & Discipline

- **Do NOT wander the filesystem or read unrelated repos/configs.** Everything you need is in this repo (`README.md`, `workflow/lightflow.yaml`, `etc/fakechroot/debian-dynamic.env`, `Dockerfile`, `bootstrap.sh`, `enter.sh`).
- **Probe only what the `locate` gate asks for** (`$PREFIX`, `$HOME`, and the exact engine binaries). Do not guess paths and do not scan `$HOME` or `$PREFIX` broadly.
- **Do not assume `sid` or `debian-dynamic`.** Ask the user (or read from the `intent` gate payload) for:
  - `intent`: `bootstrap` | `fetch_deb` | `teardown`
  - `engine`: `fakechroot` (`fakechroot-ng`) | `proot` (`pd`)
  - `suite`: `sid` | `trixie` | `bookworm` | `testing` | etc.
  - `name` / `target`: container name (`--name`) or rootfs path (`TARGET`)
- **Never bypass Termux Bionic `apt`'s root check.** Use Debian's own `apt` inside the container, or a non-root Termux UID.

## How to Run (Gate-Driven Lightflow)

Step through [workflow/lightflow.yaml](workflow/lightflow.yaml) using the bundled runner (`actions: []`, `operator_action` gates):

```sh
./bin/lightflow start --lightflow=workflow/lightflow.yaml --log_id=<id>
./bin/lightflow resume --log_id=<id> --stage=<gate> --resolution=APPROVE --payload='<json>'
```

Or run the CLI directly (see `./bootstrap.sh --help`, `./enter.sh --help`, `./bootstrap.sh ai --help`).
