# NixOS Security Center — Usage Guide

## Installation

### For Flake users

Add to your `flake.nix`:

```nix
{
  inputs = {
    nixos-security-center.url = "github:jdnitrap/nixos_security_center";
  };

  outputs = { self, nixpkgs, nixos-security-center }:
    {
      nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./configuration.nix
          nixos-security-center.nixosModules.default
          {
            securityCenter.enable = true;
            securityCenter.profile = "balanced";
            securityCenter.ui.enable = true;
          }
        ];
      };
    };
}
```

Then rebuild:

```bash
nix flake update
nixos-rebuild switch --flake .#myhost
```

### For non-flake NixOS

Clone the repository and import the module:

```nix
{
  imports = [
    /path/to/nixos_security_center/modules
  ];

  securityCenter.enable = true;
  securityCenter.profile = "balanced";
  securityCenter.ui.enable = true;
}
```

Then rebuild:

```bash
sudo nixos-rebuild switch
```

## Profiles

### baseline
Minimal security setup:
- Firewall enabled
- Password authentication disabled
- Root login disabled
- No AppArmor, auditd, or fail2ban
- No hardening sysctls

**Use for:** Testing, isolated lab environments

### balanced (default)
Good security/usability balance:
- Firewall enabled
- Password authentication disabled
- Root login disabled
- AppArmor enabled
- fail2ban enabled
- Moderate sysctls
- File integrity monitoring disabled

**Use for:** Production servers, desktops, most deployments

### hardened
Maximum security:
- Firewall enabled
- Password authentication disabled
- Root login disabled
- AppArmor enabled
- fail2ban enabled
- Strict sysctls
- auditd enabled
- File integrity monitoring enabled
- Stricter SSH settings (no TCP/X11 forwarding)

**Use for:** High-security environments, sensitive services

## Configuration Options

### Core module

```nix
securityCenter.enable = true;                        # Enable the module
securityCenter.profile = "balanced";                 # baseline | balanced | hardened
securityCenter.ui.enable = true;                     # Enable the web UI and agent
securityCenter.ui.port = 9270;                       # UI port (localhost only)
```

### Network

```nix
securityCenter.network.firewallEnable = true;        # null = profile default
```

### Hardening

```nix
securityCenter.hardening.apparmor = true;            # AppArmor
securityCenter.hardening.auditd = true;              # auditd
securityCenter.hardening.fail2ban = true;            # fail2ban
securityCenter.hardening.strictSysctl = true;        # Hardened sysctls
securityCenter.hardening.sshPasswordAuth = false;    # Allow SSH passwords
securityCenter.hardening.sshRootLogin = false;       # Allow SSH root login
```

### Custom features

```nix
securityCenter.custom.sshPort = 22;                  # SSH listening port
securityCenter.custom.automaticUpdates = false;      # Enable automatic NixOS updates
securityCenter.custom.fileIntegrityMonitoring = true; # Enable AIDE
```

### Updates

```nix
securityCenter.updates.showGenerationInfo = true;    # Expose NixOS version to UI
```

### Identity

```nix
securityCenter.identity.reportSecureBoot = true;     # Report Secure Boot status
```

### Visibility

```nix
securityCenter.visibility.journalAuthFailures = true; # Show auth failures in UI
```

## Using the UI

### Opening the dashboard

After enabling and rebuilding, open the UI:

```bash
# Option 1: Use the launcher
security-center-ui

# Option 2: Open manually
xdg-open http://127.0.0.1:9270

# Option 3: SSH tunnel from remote
ssh user@host -L 9270:127.0.0.1:9270
# Then open http://127.0.0.1:9270 locally
```

### Understanding the dashboard

The UI shows five security areas:

- **Network**: Firewall status and listening ports
- **Updates**: NixOS generation and version info
- **Hardening**: Profile, AppArmor, fail2ban, auditd, SSH settings
- **Identity**: Secure Boot, TPM, SSH host key fingerprint
- **Visibility**: auditd/fail2ban status, recent auth failures
- **Custom**: SSH port, file integrity monitoring, automatic updates

Each area shows a traffic light: **ok** (green), **warn** (yellow), or **bad** (red).

### Desired state

The UI allows you to save a desired security profile locally. Changes are written to `/var/lib/security-center/desired.json` and can be used to track intended configuration.

**Note:** Applying desired state still requires editing your NixOS config and running `nixos-rebuild switch`.

## Demo VM

Build and run the demo:

```bash
nixos-rebuild build-vm --flake .#demo
./result/bin/run-security-center-demo-vm
```

Inside the VM:
- User: `demo`, password: `demo` (autologin enabled)
- SSH is available; test SSH hardening
- Run `security-center-ui` or open `http://127.0.0.1:9270`

## API endpoints

The agent exposes a JSON API (localhost only):

```bash
# Health check
curl http://127.0.0.1:9270/api/health

# Full status
curl http://127.0.0.1:9270/api/status

# Desired state (read)
curl http://127.0.0.1:9270/api/desired

# Desired state (write)
curl -X POST http://127.0.0.1:9270/api/desired \
  -H "Content-Type: application/json" \
  -d '{"version": 1, "profile": "hardened"}'
```

## Security notes

- **Agent is localhost-only by default.** It binds to 127.0.0.1 and cannot be opened on the firewall.
- **No private keys or secrets are exposed.** The UI shows only non-sensitive security posture.
- **Configuration changes are still manual.** The UI does not auto-rebuild your system; use `nixos-rebuild` normally.
- **Audit logs are not retained by the agent.** auditd/fail2ban logs come from your systemd journal.

## Troubleshooting

### Agent not running

Check if the service is active:

```bash
systemctl status security-center-agent
journalctl -u security-center-agent -n 20
```

### UI shows "warn" for a healthy service

- AppArmor/fail2ban may be configured but not active if profile defaults were overridden
- Generation info may not be available on immutable systems
- TPM/Secure Boot may not be present in VMs

### Can't connect to agent

- Check that `securityCenter.ui.enable = true` in your config
- Verify the port: `curl http://127.0.0.1:9270/api/health`
- Check firewall rules: `firewall-cmd --list-all` or `nft list ruleset`

### SSH hardening breaks my setup

The module sets sensible defaults but may conflict with your SSH needs. Override individually:

```nix
securityCenter.enable = true;
securityCenter.hardening.sshPasswordAuth = true; # Allow passwords if needed
```

## Examples

### Desktop with file integrity monitoring

```nix
{
  securityCenter.enable = true;
  securityCenter.profile = "balanced";
  securityCenter.ui.enable = true;
  securityCenter.custom.fileIntegrityMonitoring = true;
}
```

### Server with automatic updates

```nix
{
  securityCenter.enable = true;
  securityCenter.profile = "hardened";
  securityCenter.ui.enable = true;
  securityCenter.custom.automaticUpdates = true;
  securityCenter.custom.sshPort = 2222; # Non-standard SSH port
}
```

### Development machine (permissive)

```nix
{
  securityCenter.enable = true;
  securityCenter.profile = "baseline";
  securityCenter.ui.enable = false; # UI optional
}
```

## Development

See [ARCHITECTURE.md](ARCHITECTURE.md) for implementation details.
