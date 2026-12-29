# NixOS Security Center — Network Status Details

The Network panel shows your firewall status and listening ports. This document explains what you're seeing and what it means.

## Firewall status

The agent checks:
- **Service active** — Is the firewall service running right now?
- **Enabled at boot** — Is the firewall configured to start on boot?
- **Listening ports** — What services are listening for incoming connections?

### Understanding the states

**Active = running now.** If not active:
- Firewall service may have crashed or been manually stopped
- Check: `systemctl status firewall.service`

**Enabled at boot = configured to start on boot.** Options:
- `enabled` — Starts on every boot (recommended)
- `disabled` — Will not start on boot
- `masked` — Administratively disabled

If you change `networking.firewall.enable` in your config, you must rebuild:

```bash
sudo nixos-rebuild switch
```

## Listening ports

Shows all ports currently listening for connections:

```
TCP  LISTEN  127.0.0.1:9270
UDP  -       127.0.0.1:53
TCP  LISTEN  0.0.0.0:22
```

**Fields:**
- **Proto** — TCP or UDP
- **State** — LISTEN (TCP) or empty (UDP)
- **Local** — `address:port` where the service listens

### What each means

**127.0.0.1 (localhost)** — Only accessible locally:
- 127.0.0.1:9270 — Security Center UI (expected, safe)
- 127.0.0.1:53 — DNS resolver (expected if DNS service is running)

**0.0.0.0 or :: (all interfaces)** — Accessible from the network:
- 0.0.0.0:22 — SSH (common on servers; ensure it's hardened)
- 0.0.0.0:80 — HTTP web server
- 0.0.0.0:443 — HTTPS web server

**Specific IP address** — Only on that network interface:
- 192.168.1.5:3306 — MySQL on a specific interface (firewall can block others)

### Unexpected ports?

If you see a port you don't recognize:

1. **Check what service is listening:**
   ```bash
   ss -tulpn | grep :PORT_NUMBER
   # Example: ss -tulpn | grep :8080
   ```

2. **Check your NixOS config for that service:**
   ```bash
   grep -r "port.*8080" /etc/nixos/
   ```

3. **Decide if it's needed:**
   - Is it a service you use? Keep it.
   - Is it something old? Disable it in your config.
   - Is it unknown? Investigate before leaving it.

4. **Disable if unneeded:**
   ```nix
   services.myService.enable = false;  # Then rebuild
   ```

## Firewall configuration

The module sets `networking.firewall.enable` based on your profile:
- **baseline** — Enabled
- **balanced** — Enabled
- **hardened** — Enabled

To change it:

```nix
securityCenter.network.firewallEnable = false;  # Disable firewall (not recommended)
```

### Firewall rules

The Security Center module doesn't set firewall rules; that's your responsibility. Use `networking.firewall.allowedTCPPorts`:

```nix
networking.firewall = {
  enable = true;
  allowedTCPPorts = [ 22 80 443 ];
  allowedUDPPorts = [ 53 ];  # DNS
};
```

Everything else is blocked by default (good security).

## Security implications

**Open ports = potential attack surface.** Each listening port:
- Could have bugs (exploitable vulnerabilities)
- Needs to be monitored and kept updated
- Should have strong authentication (if remote access)

**What you should do:**
1. Only open ports you actually need
2. Keep services updated (NixOS helps with this)
3. Use firewall rules to restrict access (allowlist, not blocklist)
4. Monitor for unexpected ports appearing

## Example scenarios

### Web server (HTTP + HTTPS)

```nix
networking.firewall = {
  enable = true;
  allowedTCPPorts = [ 22 80 443 ];
};
```

Expected listening ports:
- 0.0.0.0:22 (SSH for administration)
- 0.0.0.0:80 (HTTP)
- 0.0.0.0:443 (HTTPS)
- 127.0.0.1:9270 (Security Center UI)

### Desktop (no network services)

```nix
networking.firewall = true;
services.openssh.enable = false;
```

Expected listening ports:
- 127.0.0.1:9270 (Security Center UI only)
- Maybe some system services (mDNS, etc.)

### Database server (SSH admin only)

```nix
networking.firewall = {
  enable = true;
  allowedTCPPorts = [ 22 ];  # SSH for admin access only
};

# Database binds to localhost only
services.postgresql.settings.listen_addresses = "127.0.0.1";
```

Expected listening ports:
- 0.0.0.0:22 (SSH)
- 127.0.0.1:5432 (PostgreSQL, local only)
- 127.0.0.1:9270 (Security Center UI)

## API endpoint

The agent collects this data via:

```bash
curl http://127.0.0.1:9270/api/status | jq .network
```

Returns:

```json
{
  "network": {
    "serviceActive": true,
    "enabledAtBoot": "enabled",
    "listening": [
      {
        "proto": "tcp",
        "state": "LISTEN",
        "local": "127.0.0.1:9270",
        "port": "9270"
      }
    ]
  }
}
```

## Troubleshooting

### Firewall service won't start

```bash
sudo systemctl restart firewall.service
journalctl -u firewall.service -n 20
```

Check for syntax errors in your firewall rules.

### Port appears but I didn't open it

The port may be from:
- A system service (systemd-resolved, etc.)
- A service you have enabled but forgot about
- An older config that hasn't been rebuilt

Check:

```bash
ss -tulpn | grep :PORT
# Look at the "PID/Program name" column
```

### I need to open a port dynamically

Security Center doesn't support dynamic port opening (by design). Edit your NixOS config and rebuild:

```nix
networking.firewall.allowedTCPPorts = [ 22 8080 ];  # Added 8080
```

Then:

```bash
sudo nixos-rebuild switch
```

### Too many ports are open

You can close all but essential ones:

```nix
networking.firewall.allowedTCPPorts = [ 22 ];  # SSH only
networking.firewall.allowedUDPPorts = [ ];
```

Rebuilding will apply the change immediately.

## See also

- [USAGE.md](USAGE.md) — Configuration guide
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — Common issues
- NixOS Manual: `networking.firewall` options
