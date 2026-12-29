#!/usr/bin/env python3
"""Localhost-only agent for NixOS Security Center."""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import urlparse


def run(cmd: list[str], timeout: float = 5.0) -> tuple[int, str, str]:
    try:
        p = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
        return p.returncode, p.stdout or "", p.stderr or ""
    except (FileNotFoundError, subprocess.TimeoutExpired) as e:
        return 127, "", str(e)


def read_json(path: Path, default: Any) -> Any:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return default


def unit_active(name: str) -> bool:
    code, out, _ = run(["systemctl", "is-active", name])
    return code == 0 and out.strip() == "active"


def bool_file(path: str) -> bool | None:
    try:
        return Path(path).read_text(encoding="utf-8").strip() == "1"
    except OSError:
        return None


def listening_ports() -> list[dict[str, Any]]:
    code, out, _ = run(["ss", "-tulpn"])
    if code != 0:
        return []
    rows: list[dict[str, Any]] = []
    for line in out.splitlines()[1:]:
        parts = line.split()
        if len(parts) < 5:
            continue
        local = parts[4]
        proto = parts[0]
        state = parts[1] if proto.startswith("tcp") else "listen" if proto.startswith("udp") else ""

        rows.append(
            {
                "proto": proto,
                "state": state,
                "local": local,
                "port": local.split(":")[-1] if ":" in local else "unknown",
            }
        )
    return rows[:100]


def firewall_status() -> dict[str, Any]:
    enabled = unit_active("firewall.service") or unit_active("nftables.service")
    code, out, _ = run(["systemctl", "is-enabled", "firewall.service"])
    enabled_boot = out.strip() if code == 0 else "unknown"
    return {
        "serviceActive": enabled,
        "enabledAtBoot": enabled_boot,
        "listening": listening_ports(),
    }


def generation_info() -> dict[str, Any]:
    info: dict[str, Any] = {}
    code, out, _ = run(["nixos-version", "--json"])
    if code == 0:
        try:
            info["nixosVersion"] = json.loads(out)
        except json.JSONDecodeError:
            info["nixosVersionRaw"] = out.strip()
    else:
        code2, out2, _ = run(["nixos-version"])
        info["nixosVersionRaw"] = out2.strip() if code2 == 0 else None

    code, out, _ = run(["readlink", "-f", "/run/current-system"])
    info["currentSystem"] = out.strip() if code == 0 else None

    # Generation number from the system profile symlink when present.
    code, out, _ = run(["readlink", "/nix/var/nix/profiles/system"])
    if code == 0:
        m = re.search(r"system-(\d+)-link", out.strip())
        if m:
            info["generation"] = int(m.group(1))
        info["systemProfile"] = out.strip()
    return info


def hardening_status(profile: dict[str, Any]) -> dict[str, Any]:
    return {
        "profile": profile.get("profile"),
        "apparmor": {
            "configured": (profile.get("hardening") or {}).get("apparmor"),
            "active": unit_active("apparmor.service"),
        },
        "auditd": {
            "configured": (profile.get("hardening") or {}).get("auditd"),
            "active": unit_active("auditd.service"),
        },
        "fail2ban": {
            "configured": (profile.get("hardening") or {}).get("fail2ban"),
            "active": unit_active("fail2ban.service"),
        },
        "strictSysctl": (profile.get("hardening") or {}).get("strictSysctl"),
        "ssh": {
            "passwordAuth": (profile.get("hardening") or {}).get("sshPasswordAuth"),
            "rootLogin": (profile.get("hardening") or {}).get("sshRootLogin"),
            "sshdActive": unit_active("sshd.service") or unit_active("ssh.service"),
        },
    }


def identity_status() -> dict[str, Any]:
    secure_boot = bool_file("/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c")
    # efivar may be binary; fall back to bootctl
    if secure_boot is None:
        code, out, _ = run(["bootctl", "status"])
        if code == 0:
            secure_boot = "Secure Boot: enabled" in out or "Secure Boot: active" in out

    tpm = Path("/dev/tpm0").exists() or Path("/dev/tpmrm0").exists()

    host_fp = None
    pub = Path("/etc/ssh/ssh_host_ed25519_key.pub")
    if pub.exists():
        code, out, _ = run(["ssh-keygen", "-lf", str(pub)])
        if code == 0:
            host_fp = out.strip()

    return {
        "secureBoot": secure_boot,
        "tpmPresent": tpm,
        "sshHostKeyFingerprint": host_fp,
        "note": "Private keys and secret values are never exposed by this agent.",
    }


def visibility_status() -> dict[str, Any]:
    failures: list[str] = []
    code, out, _ = run(
        [
            "journalctl",
            "-u",
            "sshd",
            "-u",
            "ssh",
            "--since",
            "24 hours ago",
            "-n",
            "200",
            "--no-pager",
        ],
        timeout=8.0,
    )
    if code == 0:
        for line in out.splitlines():
            low = line.lower()
            if "failed password" in low or "authentication failure" in low or "invalid user" in low:
                failures.append(line[-240:])
                if len(failures) >= 15:
                    break
    return {
        "auditdActive": unit_active("auditd.service"),
        "fail2banActive": unit_active("fail2ban.service"),
        "recentAuthFailures": failures,
    }


def custom_status(profile: dict[str, Any]) -> dict[str, Any]:
    custom = profile.get("custom", {})
    ssh_port = custom.get("sshPort", 22)

    auto_update_configured = custom.get("automaticUpdates", False)
    auto_update_active = unit_active("nixos-upgrade.service") or unit_active("nixos-upgrade.timer")

    return {
        "sshPort": ssh_port,
        "automaticUpdatesConfigured": auto_update_configured,
        "automaticUpdatesActive": auto_update_active,
    }


def summary_status(status: dict[str, Any]) -> dict[str, Any]:
    """Quick summary of overall security posture."""
    lights = status.get("lights", {})
    ok_count = sum(1 for v in lights.values() if v == "ok")
    warn_count = sum(1 for v in lights.values() if v == "warn")
    bad_count = sum(1 for v in lights.values() if v == "bad")

    overall = "ok" if bad_count == 0 and warn_count <= 1 else "warn" if bad_count == 0 else "bad"

    return {
        "overall": overall,
        "ok": ok_count,
        "warn": warn_count,
        "bad": bad_count,
        "totalAreas": len(lights),
    }


def area_lights(status: dict[str, Any]) -> dict[str, str]:
    """Return ok | warn | bad for each area."""
    fw = status["network"]["serviceActive"]
    network = "ok" if fw else "warn"

    gen = status["updates"].get("generation")
    updates = "ok" if gen is not None else "warn"

    h = status["hardening"]
    if h["apparmor"]["configured"] and not h["apparmor"]["active"]:
        hardening = "warn"
    elif h["fail2ban"]["configured"] and not h["fail2ban"]["active"]:
        hardening = "warn"
    else:
        hardening = "ok"

    identity = "ok" if status["identity"].get("tpmPresent") is not None else "warn"

    vis = status["visibility"]
    visibility = "warn" if vis["recentAuthFailures"] else "ok"

    return {
        "network": network,
        "updates": updates,
        "hardening": hardening,
        "identity": identity,
        "visibility": visibility,
    }


def build_status(state_dir: Path) -> dict[str, Any]:
    profile = read_json(Path("/etc/security-center/profile.json"), {})
    desired = read_json(state_dir / "desired.json", {"version": 1})
    status = {
        "ok": True,
        "profile": profile,
        "desired": desired,
        "network": firewall_status(),
        "updates": generation_info(),
        "hardening": hardening_status(profile),
        "identity": identity_status(),
        "visibility": visibility_status(),
        "custom": custom_status(profile),
    }
    status["lights"] = area_lights(status)
    status["summary"] = summary_status(status)
    return status


class Handler(BaseHTTPRequestHandler):
    ui_root: Path
    state_dir: Path

    def log_message(self, fmt: str, *args: Any) -> None:
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))

    def _send(self, code: int, body: bytes, content_type: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _json(self, code: int, obj: Any) -> None:
        data = json.dumps(obj, indent=2).encode("utf-8")
        self._send(code, data, "application/json; charset=utf-8")

    def do_GET(self) -> None:  # noqa: N802
        path = urlparse(self.path).path
        if path == "/api/health":
            self._json(200, {"ok": True, "service": "security-center-agent"})
            return
        if path == "/api/status":
            self._json(200, build_status(self.state_dir))
            return
        if path == "/api/desired":
            self._json(200, read_json(self.state_dir / "desired.json", {"version": 1}))
            return

        # Static UI
        rel = "index.html" if path in ("", "/") else path.lstrip("/")
        if ".." in rel or rel.startswith("/"):
            self._json(400, {"error": "bad path"})
            return
        file_path = (self.ui_root / rel).resolve()
        if not str(file_path).startswith(str(self.ui_root.resolve())):
            self._json(400, {"error": "bad path"})
            return
        if not file_path.is_file():
            self._json(404, {"error": "not found"})
            return
        data = file_path.read_bytes()
        ctype = "text/plain; charset=utf-8"
        if rel.endswith(".html"):
            ctype = "text/html; charset=utf-8"
        elif rel.endswith(".css"):
            ctype = "text/css; charset=utf-8"
        elif rel.endswith(".js"):
            ctype = "application/javascript; charset=utf-8"
        elif rel.endswith(".svg"):
            ctype = "image/svg+xml"
        self._send(200, data, ctype)

    def do_POST(self) -> None:  # noqa: N802
        path = urlparse(self.path).path
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length else b"{}"
        try:
            payload = json.loads(raw.decode("utf-8") or "{}")
        except json.JSONDecodeError:
            self._json(400, {"error": "invalid json"})
            return

        if path == "/api/desired":
            if not isinstance(payload, dict):
                self._json(400, {"error": "object required"})
                return
            payload["version"] = int(payload.get("version") or 1)
            # Never accept secrets through this API.
            for banned in ("privateKey", "secret", "password", "token", "ageKey"):
                if banned in payload:
                    self._json(400, {"error": f"field not allowed: {banned}"})
                    return
            dest = self.state_dir / "desired.json"
            tmp = self.state_dir / "desired.json.tmp"
            tmp.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
            os.replace(tmp, dest)
            self._json(
                200,
                {
                    "ok": True,
                    "desired": payload,
                    "note": "Desired state saved. Apply by setting matching securityCenter.* options and rebuilding NixOS.",
                },
            )
            return

        self._json(404, {"error": "not found"})


def main() -> int:
    parser = argparse.ArgumentParser(description="NixOS Security Center agent")
    parser.add_argument("--port", type=int, default=9270)
    parser.add_argument("--ui", type=Path, required=True, help="UI asset directory")
    parser.add_argument("--state-dir", type=Path, default=Path("/var/lib/security-center"))
    parser.add_argument("--bind", default="127.0.0.1")
    args = parser.parse_args()

    if args.bind not in ("127.0.0.1", "::1", "localhost"):
        print("Refusing non-localhost bind in v1", file=sys.stderr)
        return 2

    args.state_dir.mkdir(parents=True, exist_ok=True)
    Handler.ui_root = args.ui
    Handler.state_dir = args.state_dir

    server = ThreadingHTTPServer((args.bind, args.port), Handler)
    print(f"security-center-agent listening on http://{args.bind}:{args.port}/", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        return 0
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
