# Agent Instructions

1. **Read `README.md` first** before making changes or running commands.
2. Check CLI usage via `./bootstrap.sh --help` and `./enter.sh --help` to choose between engines:
   - `fakechroot` (`fakechroot-ng`): Termux glibc `fakechroot` + `fakehardlink` + `fakeroot` + `debootstrap` → `$HOME/debian-dynamic`
   - `proot` (`pd`): `pd build ./Dockerfile` (`debian:sid-slim` + `APT::Sandbox::User "root";`) → `debian-dynamic`
3. Prefer running the deterministic Lightflow workflow via the bundled runner:
   ```bash
   ./bin/lightflow start \
     --lightflow=workflow/lightflow.yaml \
     --log_id=run-1 \
     --payload='{"inputs":{"engine":"fakechroot","dry_run":true}}'
   ```
4. Never bypass Termux Bionic `apt`'s root check; use either a non-root Termux UID or Debian's own `apt` inside `debian-dynamic`.
