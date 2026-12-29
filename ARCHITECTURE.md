# NixOS Security Center — Architecture

## Overview

NixOS Security Center is a declarative security posture manager for NixOS. It consists of three main components:

1. **NixOS Module** — Declares security settings via options
2. **Local Agent** — Reads security state and exposes a JSON HTTP API
3. **Web UI** — Displays security posture and desired state

All components run on localhost only; no remote administration is provided in v1.

## Components

### Module (`modules/security-center.nix`)

The module defines:
- **Options** — Configuration points for all security features
- **Profiles** — Three curated configurations (baseline, balanced, hardened)
- **Configuration** — Applies settings to the system via nixpkgs options
- **Services** — Runs the agent and sets up systemd/polkit

#### Profiles

Profiles are sets of reasonable defaults for different security levels:

```nix
profileDefaults = {
  baseline = { /* permissive */ };
  balanced = { /* recommended */ };
  hardened = { /* strict */ };
};
```

Profile values can be overridden individually:

```nix
securityCenter.profile = "balanced";
securityCenter.hardening.auditd = true;  # Override profile default
```

#### SSH Hardening

SSH settings applied to `services.openssh.settings`:
- Password authentication disabled (default)
- Root login disabled (default)
- X11 forwarding disabled
- TCP forwarding disabled
- Compression disabled
- Client alive intervals set

#### Sysctls

The `strictSysctl` option applies a comprehensive set of kernel hardening parameters:
- Kernel pointer restriction
- BPF/USERNS restrictions
- ICMP redirects disabled
- SYN cookies enabled
- File system protections
- And many others

#### AppArmor

When enabled, AppArmor profiles are compiled and enforced by the agent via systemd integration.

#### auditd

When enabled, the audit daemon is configured to log system calls and security events.

#### fail2ban

When enabled, SSH, HTTP, and other common services are monitored for brute-force attacks.

### Agent (`packages/agent/security_center_agent.py`)

The agent is a Python HTTP server that:
- Runs as a dedicated `security-center` systemd user
- Binds to 127.0.0.1:9270 only
- Reads `/etc/security-center/profile.json` (written by the module)
- Collects runtime security state from systemd, /proc, and journal
- Exposes state via JSON API

#### Key functions

- `firewall_status()` — Reads firewall service state and listening ports
- `generation_info()` — Gets NixOS version and system profile info
- `hardening_status()` — Checks AppArmor, auditd, fail2ban, SSH settings
- `identity_status()` — Reports Secure Boot, TPM, SSH host key fingerprint
- `visibility_status()` — Reads recent auth failures from journal
- `custom_status()` — Reports custom settings (SSH port, AIDE, auto-updates)
- `area_lights()` — Computes ok/warn/bad for each security area

#### API endpoints

- `GET /api/health` — Service liveness check
- `GET /api/status` — Full security posture
- `GET /api/desired` — Saved desired state
- `POST /api/desired` — Save desired state (with validation)
- `GET /`, `/app.js`, `/style.css` — Static UI assets

#### Safety features

- Request validation; path traversal prevention
- JSON validation; banned fields check (no secrets)
- Atomic file writes (write to temp, then rename)
- No privilege escalation; runs as dedicated user
- Tight systemd sandbox (ProtectSystem=strict, ProtectHome=true, NoNewPrivileges=true)

### UI (`packages/ui/src/`)

The web UI is a single-page application (SPA) written in vanilla JavaScript.

#### Structure

- `index.html` — DOM structure and layout
- `app.js` — Logic and API calls
- `style.css` — Dark/light theme-aware styling

#### Features

- Five security area panels (Network, Updates, Hardening, Identity, Visibility, Custom)
- Traffic light indicators (ok/warn/bad)
- Real-time refresh (15-second intervals)
- Desired state editor
- Responsive design (mobile-friendly)
- Dark/light mode support

#### Data flow

1. `refresh()` fetches `/api/health` and `/api/status`
2. `renderLights()` displays status indicators
3. `renderPanel()` shows detailed data for selected area
4. User can save desired profile and state
5. Auto-refresh every 15 seconds

## Security model

### Data flow

```
User browser (localhost)
    ↓
UI (127.0.0.1:9270) ← Static files from agent
    ↓
Agent (Python HTTP server)
    ↓
systemd (services, timers)
/proc (kernel state)
/etc/security-center (profile.json)
/var/lib/security-center (desired.json)
systemd journal
SSH keys (/etc/ssh)
```

### Trust boundary

- **UI ↔ Agent:** No authentication (localhost only; OS prevents network access)
- **Agent ↔ System:** Agent runs as dedicated user with minimal capabilities and sandboxing
- **User ↔ Config:** NixOS rebuild still required; UI cannot change running config

### No secrets

The agent explicitly rejects any fields containing secret/key/password/token/ageKey in API requests and never exposes them in responses. SSH host key fingerprints are shown but never the keys themselves.

## Extending the module

### Adding a new option

```nix
options.securityCenter.myFeature = {
  enable = mkEnableOption "my feature";
};

config = mkIf cfg.enable {
  services.myService.enable = true;
  # ... rest of config
};
```

### Adding a new profile

Extend `profileDefaults`:

```nix
profileDefaults = {
  # ... existing
  custom = { /* your defaults */ };
};
```

### Adding agent endpoints

Add a handler in `security_center_agent.py`:

```python
def my_status() -> dict[str, Any]:
    return { /* data */ }

# In do_GET():
if path == "/api/my-status":
    self._json(200, my_status())
    return
```

### Adding UI panels

1. Add to `AREAS` in `app.js`
2. Add title to `titles` object
3. Add `<button>` to `index.html` tabs
4. Ensure API endpoint returns data with that key

## Testing

### Unit tests

Python tests for the agent:

```bash
nix develop
python3 -m pytest packages/agent/
```

### Integration tests

The flake includes a nixosTest that:
1. Builds a minimal NixOS system with the module enabled
2. Waits for multi-user.target and the agent service
3. Verifies `/api/health` and `/api/status` respond correctly

Run with:

```bash
nix flake check
```

### Demo VM

The `nixosConfigurations.demo` provides a full test environment:

```bash
nixos-rebuild build-vm --flake .#demo
./result/bin/run-security-center-demo-vm
```

## Performance

- **Module evaluation:** ~200ms (adds minimal overhead)
- **Agent startup:** ~1 second
- **Status API response:** <100ms (most calls are local reads)
- **Memory footprint:** ~20-30 MB for agent + UI

## Future improvements (not v1)

- Multi-host fleet management
- Remote administration API (with auth)
- CVE tracking
- Compliance reporting (CIS, etc.)
- Integration with external tools (Vault, Consul, etc.)
- Custom security policies
- Performance metrics
- Alert integrations

## Development workflow

```bash
# Enter dev shell
nix develop

# Run checks
nix flake check

# Build packages
nix build .#default

# Build demo VM
nixos-rebuild build-vm --flake .#demo

# Format
nixfmt modules/ packages/ nixos/ *.nix
```

All tools are provided by the flake's devShell.
