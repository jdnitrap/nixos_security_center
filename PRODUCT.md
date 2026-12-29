# NixOS Security Center — product brief

A **general** NixOS product: declarative security module plus a local control panel.
It must work for any NixOS machine. It must not depend on one person’s flake, fleet
console, VPN mesh, or DNS stack.

## Outputs

| Output | Purpose |
|--------|---------|
| `nixosModules.default` | Enable the center and security options |
| `packages.default` | Agent + UI launcher |
| `nixosConfigurations.demo` | Optional `build-vm` smoke host |

## Pieces

1. **NixOS module** — `securityCenter.*` options, profiles, managed state import
2. **Local agent** — localhost HTTP API, status reads, safe desired-state writes
3. **UI** — five panels + home traffic lights (Network, Updates, Hardening, Identity, Visibility)
4. **Docs** — stranger-friendly install for flakes and classic NixOS

## Profiles

- `baseline` — firewall on, sensible SSH defaults, UI
- `balanced` — baseline + AppArmor when available + light sysctls + fail2ban
- `hardened` — stricter sysctls, tighter SSH, auditd, fewer open services

## Security model

- Agent and UI bind to **localhost only** by default
- No private keys or secret values in the UI
- Config changes go through managed state + normal NixOS rebuild
- No remote admin surface in v1

## Not in v1

- Fleet / multi-host consoles
- Vendor DNS filters, personal dns-lock, or mesh VPN as required deps
- CVE databases, packet capture, MITM tooling
- Anything that only works on a specific hostname or home path
