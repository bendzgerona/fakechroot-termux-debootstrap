"""Antigravity dynamic workflow (`run_workflow`) for fakechroot-termux-debootstrap."""

import json
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from workflow.actions import (
    check_prereqs,
    install_fakechroot_env,
    run_debootstrap,
    verify_rootfs,
)

payload = {"inputs": dict(args) if "args" in dir() and args else {}, "outputs": {}}

phase("Check prerequisites")
prereqs = check_prereqs(payload)
payload["outputs"]["check_prereqs"] = prereqs
log("check_prereqs:", json.dumps(prereqs))
if not prereqs["ok"]:
    raise RuntimeError(f"Missing prerequisites: {prereqs['missing']}")

phase("Install debian-dynamic.env")
env_res = install_fakechroot_env(payload)
payload["outputs"]["install_fakechroot_env"] = env_res
log("install_fakechroot_env:", json.dumps(env_res))

phase("Run debootstrap (fakechroot + fakehardlink)")
boot_res = run_debootstrap(payload)
payload["outputs"]["run_debootstrap"] = boot_res
log("run_debootstrap returncode:", boot_res["returncode"])
if boot_res["returncode"] != 0:
    raise RuntimeError(f"debootstrap failed:\n{boot_res.get('stderr_tail', '')}")

phase("Verify Debian rootfs")
ver_res = verify_rootfs(payload)
payload["outputs"]["verify_rootfs"] = ver_res
log("verify_rootfs:", json.dumps(ver_res))

print(json.dumps(payload["outputs"], indent=2))
