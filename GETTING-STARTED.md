# NixOS Security Center — Getting Started

New to NixOS Security Center? Start here.

## 30-second overview

NixOS Security Center is a **declarative security module** that:
- Manages firewall, hardening, SSH, and audit settings via NixOS options
- Shows a **dashboard** with six security areas
- Runs a **localhost-only agent** (no network exposure)
- Works on any NixOS system (no personal dependencies)

```bash
securityCenter.enable = true;
securityCenter.profile = "balanced";
securityCenter.ui.enable = true;
```

Then: `nixos-rebuild switch` → `security-center-ui`

## Installation: 5 minutes

### Step 1: Add to your config (flake users)

**flake.nix:**

```nix
inputs.nixos-security-center.url = "github:jdnitrap/nixos_security_center";

outputs = { nixpkgs, nixos-security-center, ... }: {
  nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      nixos-security-center.nixosModules.default
      { securityCenter.enable = true; }
    ];
  };
};
```

### Step 2: Rebuild

```bash
nix flake update
nixos-rebuild switch --flake .#myhost
```

### Step 3: Open the dashboard

```bash
security-center-ui
# or manually: xdg-open http://127.0.0.1:9270
```

### Non-flake users?

See [USAGE.md](USAGE.md) → "Classic NixOS (no flake)".

## What you see

### Dashboard

**Six security areas** with status lights (ok/warn/bad):

1. **Network** — Firewall on/off, what's listening
2. **Updates** — Your NixOS version and generation
3. **Hardening** — Profiles, AppArmor, fail2ban, SSH, sysctls
4. **Identity** — Secure Boot, TPM, SSH fingerprint
5. **Visibility** — Audit daemon, failed logins
6. **Custom** — SSH port, automatic updates

### Profiles

Pick one; override options as needed:

- **baseline** — Minimal; firewall + SSH hardening
- **balanced** — Recommended; + AppArmor + fail2ban
- **hardened** — Maximum security; + auditd + strict sysctls

```nix
securityCenter.profile = "balanced";  # Default
securityCenter.hardening.auditd = true;  # Override if needed
```

## First questions

### Q: Does it change my system without asking?

**No.** The UI shows your security state and can save a "desired" configuration locally. To apply changes, you edit your NixOS config and run `nixos-rebuild switch` manually. The module helps you configure; it doesn't auto-apply.

### Q: Can I access it from another computer?

**No.** It binds to `127.0.0.1:9270` only (localhost). SSH tunneling works:

```bash
ssh user@host -L 9270:127.0.0.1:9270
# Then: open http://127.0.0.1:9270 locally
```

### Q: What if I break SSH hardening?

SSH is restricted by default:
- Password auth disabled
- Root login disabled

If you lock yourself out:
1. Use a TTY if physical access available
2. Boot into rescue mode
3. SSH tunnel from another machine that has access

To allow passwords temporarily (not recommended):

```nix
securityCenter.hardening.sshPasswordAuth = true;
```

### Q: Does it use a database?

No. The agent reads live system state each time you fetch `/api/status`. No logs are stored; it uses your systemd journal.

### Q: Can I disable individual features?

Yes. Options in the module let you override any profile default:

```nix
securityCenter.profile = "balanced";
securityCenter.hardening.apparmor = false;  # Disable AppArmor
securityCenter.hardening.strictSysctl = true;  # Enable strict sysctls
securityCenter.network.firewallEnable = false;  # Disable firewall
```

See [USAGE.md](USAGE.md) for all options.

## Common next steps

### Try the demo

No NixOS machine? Build a VM:

```bash
nixos-rebuild build-vm --flake "github:jdnitrap/nixos_security_center#demo"
./result/bin/run-security-center-demo-vm
# User: demo / Password: demo
# Then: security-center-ui
```

### Use as a template

Copy `examples/` to your config:
- `examples/desktop.nix` — Desktop machine template
- `examples/server.nix` — Server machine template
- `examples/flake.nix` — Flake structure
- `examples/configuration.nix` — Non-flake structure

### Read the docs

- **[USAGE.md](USAGE.md)** — All configuration options, troubleshooting
- **[ARCHITECTURE.md](ARCHITECTURE.md)** — How it works, extending
- **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)** — Common issues

### Understand the profiles

Each profile is a preset for your security posture:

**Baseline** (simple):
```nix
securityCenter.profile = "baseline";
# Just firewall + SSH hardening, nothing else
```

**Balanced** (recommended):
```nix
securityCenter.profile = "balanced";
# Firewall + SSH hardening + AppArmor + fail2ban
# Good security without big performance impact
```

**Hardened** (strict):
```nix
securityCenter.profile = "hardened";
# Everything: auditd, strict sysctls, all hardening
# For high-security environments
```

### Customize for your use case

**Desktop:** You probably don't need SSH. Disable it:

```nix
securityCenter.profile = "balanced";
services.openssh.enable = false;
```

**Server:** You need SSH. Keep it hardened:

```nix
securityCenter.profile = "hardened";
services.openssh.enable = true;
securityCenter.hardening.sshPasswordAuth = false;
```

**Development machine:** Keep it permissive:

```nix
securityCenter.profile = "baseline";
# Or disable entirely if you don't want it
```

## Getting help

1. Check the [FAQ](TROUBLESHOOTING.md)
2. Review [USAGE.md](USAGE.md) for your use case
3. Try the [examples](examples/) that match your setup
4. File an issue on GitHub with your config (no secrets!)

## What's next?

- Configure your security posture
- Set a profile that matches your needs
- Use the dashboard to monitor your security state
- Review [USAGE.md](USAGE.md) to understand all options

**Welcome to NixOS Security Center!**
