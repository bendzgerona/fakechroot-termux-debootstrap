"""Lightflow actions for fakechroot-termux-debootstrap."""

from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent


def _cfg(payload: dict[str, Any]) -> dict[str, Any]:
    inputs = payload.get("inputs") if isinstance(payload, dict) else None
    inputs = inputs if isinstance(inputs, dict) else {}
    prefix = inputs.get("prefix") or os.environ.get("PREFIX", "/data/data/com.termux/files/usr")
    home = os.environ.get("HOME", str(Path.home()))
    return {
        "prefix": Path(prefix),
        "glibc_prefix": Path(prefix) / "glibc",
        "suite": str(inputs.get("suite") or "sid"),
        "arch": str(inputs.get("arch") or "arm64"),
        "mirror": str(inputs.get("mirror") or "http://deb.debian.org/debian"),
        "target": Path(inputs.get("target") or (Path(home) / "debian-dynamic")),
        "dry_run": bool(inputs.get("dry_run", False)),
    }


def check_prereqs(payload: dict[str, Any]) -> dict[str, Any]:
    """Verify required Termux glibc binaries and libraries are present."""
    c = _cfg(payload)
    g = c["glibc_prefix"]
    required = {
        "fakechroot": g / "bin" / "fakechroot",
        "fakeroot": g / "bin" / "fakeroot",
        "libfakehardlink": g / "lib" / "libfakehardlink.so",
        "elfloader": g / "lib" / "ld-linux-aarch64.so.1",
        "debootstrap": c["prefix"] / "bin" / "debootstrap",
    }
    missing = [name for name, path in required.items() if not path.exists()]
    return {
        "ok": len(missing) == 0,
        "missing": missing,
        "paths": {k: str(v) for k, v in required.items()},
    }


def install_fakechroot_env(payload: dict[str, Any]) -> dict[str, Any]:
    """Install etc/fakechroot/debian-dynamic.env into $PREFIX/glibc/etc/fakechroot/."""
    c = _cfg(payload)
    src = REPO_ROOT / "etc" / "fakechroot" / "debian-dynamic.env"
    dst_dir = c["glibc_prefix"] / "etc" / "fakechroot"
    dst = dst_dir / "debian-dynamic.env"

    if not src.exists():
        raise FileNotFoundError(f"Source env file missing: {src}")

    if not c["dry_run"]:
        dst_dir.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
        os.chmod(dst, 0o600)

    return {
        "installed": True,
        "source": str(src),
        "destination": str(dst),
        "dry_run": c["dry_run"],
    }


def run_debootstrap(payload: dict[str, Any]) -> dict[str, Any]:
    """Run debootstrap --variant=fakechroot under Termux glibc fakeroot + fakechroot."""
    c = _cfg(payload)
    cmd = [
        "fakeroot",
        "fakechroot",
        "-e",
        "debian-dynamic",
        "debootstrap",
        "--variant=fakechroot",
        f"--arch={c['arch']}",
        c["suite"],
        str(c["target"]),
        c["mirror"],
    ]

    if c["dry_run"]:
        return {
            "returncode": 0,
            "dry_run": True,
            "command": cmd,
            "target": str(c["target"]),
        }

    env = os.environ.copy()
    env.pop("LD_PRELOAD", None)
    env.pop("LD_LIBRARY_PATH", None)
    env["PATH"] = f"{c['glibc_prefix'] / 'bin'}:{env.get('PATH', '')}"

    proc = subprocess.run(cmd, env=env, capture_output=True, text=True)
    return {
        "returncode": proc.returncode,
        "dry_run": False,
        "command": cmd,
        "target": str(c["target"]),
        "stdout_tail": proc.stdout[-2000:],
        "stderr_tail": proc.stderr[-2000:],
    }


def verify_rootfs(payload: dict[str, Any]) -> dict[str, Any]:
    """Check key files inside the bootstrapped Debian rootfs."""
    c = _cfg(payload)
    target = c["target"]
    if c["dry_run"]:
        return {"verified": True, "dry_run": True, "target": str(target)}

    checks = {
        "os_release": (target / "etc" / "os-release").exists(),
        "apt_get": (target / "usr" / "bin" / "apt-get").exists(),
        "bash": (target / "bin" / "bash").exists() or (target / "usr" / "bin" / "bash").exists(),
    }
    return {
        "verified": all(checks.values()),
        "dry_run": False,
        "target": str(target),
        "checks": checks,
    }
