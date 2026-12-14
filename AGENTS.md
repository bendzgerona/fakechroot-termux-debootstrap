# Agent Instructions

1. **Read `README.md` first** before making changes or running commands.
2. **Do not assume `sid` or `debian-dynamic`** — ask the user (or read from inputs) which:
   - **engine**: `fakechroot` (`fakechroot-ng`) or `proot` (`pd`)
   - **suite**: `sid`, `trixie`, `bookworm`, `testing`, etc.
   - **name / target**: container name (`--name`) or rootfs path (`TARGET`)
   Check CLI flags via `./bootstrap.sh --help` and `./enter.sh --help`.
3. Prefer running the deterministic Lightflow workflow via the bundled runner:
   ```bash
   ./bin/lightflow start \
     --lightflow=workflow/lightflow.yaml \
     --log_id=run-1 \
     --payload='{"inputs":{"engine":"fakechroot","dry_run":true}}'
   ```
4. Never bypass Termux Bionic `apt`'s root check; use either a non-root Termux UID or Debian's own `apt` inside `debian-dynamic`.
