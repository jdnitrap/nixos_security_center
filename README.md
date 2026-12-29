# NixOS Security Center

Declarative security posture for **any** NixOS machine, plus a local control panel.

- **Module** — profiles and options for firewall, hardening, updates visibility, identity checks, and threat visibility
- **Agent** — localhost-only status API
- **UI** — simple dashboard for the five security areas

This project is not tied to any one person’s flake, fleet console, or VPN setup.

## Quick start (flake)

```nix
{
  inputs.nixos-security-center.url = "github:jdnitrap/nixos_security_center";

  outputs = { nixpkgs, nixos-security-center, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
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

Rebuild, then open the UI:

```bash
xdg-open http://127.0.0.1:9270
# or: security-center-ui
```

## Classic NixOS (no flake consumer)

Fetch the module and import it, or vendor this repository and add:

```nix
{
  imports = [ /path/to/nixos_security_center/modules ];
  securityCenter.enable = true;
  securityCenter.profile = "baseline";
}
```

## What you get

| Area | Status | Safe actions |
|------|--------|----------------|
| Network | Firewall, open/listening ports | Common firewall toggles via managed state |
| Updates | Generation age / revision | Check status; rebuild remains a normal NixOS step |
| Hardening | Profile, AppArmor, sysctls, SSH posture | Switch profile / enable supported features |
| Identity | Secure Boot / TPM presence, SSH fingerprint | Presence only — no private keys |
| Visibility | auditd, fail2ban, recent auth failures | Enable supported units |

## Demo VM

```bash
nixos-rebuild build-vm --flake .#demo
./result/bin/run-demo-vm
```

## Development

```bash
nix flake check
nix build .#default
```

## License

MIT — see [LICENSE](LICENSE).

## Product notes

See [PRODUCT.md](PRODUCT.md).
