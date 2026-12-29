# NixOS Security Center — product brief

A **general** NixOS product: declarative security module plus a local control panel.
It must work for any NixOS machine. It must not depend on one person’s flake, fleet
console, VPN mesh, or DNS stack.

## Outputs

| Output | Purpose |
|--------|---------|
| `nixosModules.default` | Enable the center and security options |
| `packages.default` | Agent + UI launcher + all tools |
| `nixosConfigurations.demo` | Optional `build-vm` smoke host |
| `devShells.default` | Development tools (testing, formatting) |

## Pieces

1. **NixOS module** — Declarative options for firewall, hardening, SSH, updates, audit
2. **Three profiles** — baseline, balanced, hardened with sensible defaults
3. **Local agent** — Python HTTP API (localhost only), security state collection
4. **Dashboard UI** — Six security area panels, light/dark mode, real-time refresh
5. **Full documentation** — USAGE, ARCHITECTURE, TROUBLESHOOTING, examples
6. **Tests and examples** — Integration tests, unit tests, config examples

## Profiles

### Baseline
- Firewall enabled
- SSH keys only, no password auth, no root login
- No AppArmor, auditd, or fail2ban
- Minimal overhead
- Use for: Testing, isolated environments, minimal installs

### Balanced (recommended)
- Firewall enabled
- SSH hardened as above
- AppArmor enabled
- fail2ban enabled for SSH/HTTP
- Moderate sysctls for security without impact
- Good balance of security and usability
- Use for: Desktops, workstations, most servers

### Hardened
- All balanced features
- Strict kernel hardening sysctls (25+ parameters)
- auditd for audit trail
- Maximum SSH restrictions
- No TCP/X11 forwarding
- Use for: High-security environments, sensitive workloads

## Six security areas

| Area | What | How | UI shows |
|------|------|-----|----------|
| Network | Firewall state, listening ports | systemd service checks, `ss` output | Active/inactive, port list |
| Updates | NixOS generation, age, version | `nixos-version`, generation count | Current version, generation # |
| Hardening | Profiles, AppArmor, fail2ban, SSH, sysctls | systemd unit checks, /etc config | Active services, settings |
| Identity | Secure Boot, TPM, SSH host fingerprint | /sys files, `ssh-keygen`, `bootctl` | Presence indicators, fingerprint |
| Visibility | Audit daemon, fail2ban, auth failures | systemd units, journalctl auth logs | Active status, recent failures |
| Custom | SSH port, automatic updates | Custom options in profile | Settings values |

## Security model

- **Agent localhost-only** — Binds 127.0.0.1:9270 only; no firewall exposure
- **No secrets in UI** — API rejects privateKey/secret/password/token fields
- **Declarative config** — All settings via `securityCenter.*` options; NixOS rebuild to apply
- **No auto-changes** — UI shows state and can save desired intent; rebuild is manual
- **Minimal surface** — Agent runs as dedicated user, strict systemd sandbox

## Desired state

UI can save a local "desired" JSON file with intended configuration. This is **not** applied automatically; it’s a planning tool. Users review the desired state, update their NixOS config manually, and rebuild. This keeps the security model simple and predictable.

## Not in v1

- Fleet / multi-host consoles
- Remote administration API
- Automatic config application
- CVE tracking or patch advisory
- Packet capture, MITM tooling
- Personal DNS filters, VPN, mesh as dependencies
- Anything specific to one person’s setup

## Success criteria (v1 MVP)

- ✅ Works for any NixOS system
- ✅ Three profiles with sensible defaults
- ✅ Six security areas with real data
- ✅ Dashboard UI with light/dark mode
- ✅ Localhost-only agent with no exposed secrets
- ✅ All documentation for strangers
- ✅ Demo VM and examples
- ✅ All tests pass
- ✅ No personal dependencies
