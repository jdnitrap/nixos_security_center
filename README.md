# NixOS Security Center

**Declarative security posture for any NixOS machine, plus a local control panel.**

A general-purpose NixOS module for managing security settings across firewalls, hardening, updates, identity, and threat visibility. No dependency on personal flakes, fleet consoles, or VPNs—works for everyone.

- 📊 **Dashboard UI** — Five security areas in one view; dark/light mode
- 🔒 **Profiles** — baseline, balanced, hardened; override per-option
- 🏘️ **Localhost only** — No remote surface; no exposed secrets
- 🔧 **Declarative** — All configuration in NixOS options; `nixos-rebuild` to apply

## Quickstart

### Flake users

```nix
{
  inputs.nixos-security-center.url = "github:jdnitrap/nixos_security_center";

  outputs = { nixpkgs, nixos-security-center, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        nixos-security-center.nixosModules.default
        {
          securityCenter.enable = true;
          securityCenter.profile = "balanced"; # baseline | balanced | hardened
          securityCenter.ui.enable = true;
        }
      ];
    };
  };
}
```

Then:

```bash
nix flake update
nixos-rebuild switch --flake .#myhost
security-center-ui  # or: xdg-open http://127.0.0.1:9270
```

### Non-flake users

```nix
{
  imports = [ /path/to/nixos_security_center/modules ];
  securityCenter.enable = true;
  securityCenter.profile = "balanced";
  securityCenter.ui.enable = true;
}
```

Then:

```bash
sudo nixos-rebuild switch
security-center-ui
```

## Documentation

- **[USAGE.md](USAGE.md)** — Installation, configuration, troubleshooting, examples
- **[ARCHITECTURE.md](ARCHITECTURE.md)** — Design, components, extending, testing
- **[PRODUCT.md](PRODUCT.md)** — Product vision and v1 scope

## What you get

| Area | Insight | Controls |
|------|---------|----------|
| **Network** | Firewall active, listening ports | Firewall on/off via config |
| **Updates** | NixOS generation, age | Check status; rebuild to update |
| **Hardening** | Profiles, AppArmor, fail2ban, sysctls, SSH | Configure via options |
| **Identity** | Secure Boot, TPM, SSH host fingerprint | Report status (no keys) |
| **Visibility** | auditd/fail2ban status, recent auth failures | Enable/disable via options |
| **Custom** | SSH port, file integrity monitoring, auto-updates | Configure per option |

## Profiles

- **baseline** — Firewall + SSH hardening; minimal overhead
- **balanced** — baseline + AppArmor + fail2ban + moderate sysctls (recommended)
- **hardened** — Maximum security: strict sysctls, auditd, file integrity, all hardening enabled

Override individual options per profile:

```nix
securityCenter.profile = "balanced";
securityCenter.hardening.auditd = true;  # Enable auditd (not in balanced by default)
securityCenter.custom.automaticUpdates = true;
```

## Demo

Test-drive with a VM:

```bash
nix develop
nixos-rebuild build-vm --flake .#demo
./result/bin/run-security-center-demo-vm
```

Inside: `demo` user, autologin, SSH available, UI at `http://127.0.0.1:9270`.

## Development

```bash
nix develop  # Enter shell with tools
nix flake check  # Validate + run tests
nix build .#default  # Build packages
nixfmt *.nix modules/ packages/  # Format
```

## License

MIT — see [LICENSE](LICENSE).

## Product vision

See [PRODUCT.md](PRODUCT.md) for philosophy and v1 scope.
