# NixOS Security Center — Troubleshooting Guide

## Common issues and solutions

### Agent not starting

**Symptom:** Service is in `failed` state, UI shows connection refused.

```bash
systemctl status security-center-agent
journalctl -u security-center-agent -n 30
```

**Solutions:**
- Check that `securityCenter.ui.enable = true` in your config
- Verify the port is not in use: `ss -tlnp | grep 9270`
- Check sandbox permissions in service config
- Ensure `/var/lib/security-center` exists and is owned by `security-center` user

```bash
sudo ls -la /var/lib/security-center
```

### UI shows "warn" for services I know are running

This usually means services are configured but not currently active.

**Examples:**
- AppArmor: Configured in profile but module not loaded (some systems don't support it)
- auditd: Configured but requires kernel audit support; not all VMs have it
- fail2ban: Configured but no jails are active (needs SSH or other services)

**Check status:**

```bash
systemctl status apparmor.service
systemctl status auditd.service
systemctl status fail2ban.service
```

**Solution:** Override individual options if services aren't compatible with your hardware:

```nix
securityCenter.profile = "hardened";
securityCenter.hardening.auditd = false;  # Disable if not supported
```

### Can't connect to UI

**Symptom:** `curl http://127.0.0.1:9270` returns connection refused.

**Check:**

1. Is the agent service running?
   ```bash
   systemctl is-active security-center-agent
   ```

2. Is the port correct?
   ```bash
   grep "ui.port" /etc/security-center/profile.json
   ```

3. Is firewall blocking localhost? (Unlikely, but check)
   ```bash
   sudo nft list ruleset | grep 9270
   ```

4. Check agent logs for errors:
   ```bash
   journalctl -u security-center-agent -f
   ```

### SSH hardening breaks my setup

**Symptom:** Can't SSH in after enabling security center.

SSH settings in the module are:
- Password authentication disabled
- Root login disabled
- X11 forwarding disabled
- TCP forwarding disabled

**Solutions:**

1. **If you need passwords temporarily:**
   ```nix
   securityCenter.hardening.sshPasswordAuth = true;
   ```

2. **If you need root login:**
   ```nix
   securityCenter.hardening.sshRootLogin = true;
   ```

3. **If you need key-based access with more options:**
   Override SSH settings entirely:
   ```nix
   securityCenter.enable = true;  # Still get other features
   services.openssh.settings.PasswordAuthentication = false;
   services.openssh.settings.X11Forwarding = true;  # What you need
   ```

4. **If you need to regain access:**
   - Boot into a recovery/rescue mode
   - Or use a TTY if physical access is available
   - Or temporarily revert the config and rebuild

### Module won't evaluate

**Symptom:** `nix flake check` fails with undefined option errors.

**Check the error message:**
- Look for "does not exist" — the option name may be wrong
- Check [USAGE.md](USAGE.md) for the correct option name
- Ensure you're using the latest version: `nix flake update`

**Example fix:**
```
error: The option `securityCenter.hardnening.apparmor` does not exist
```
(Note the typo: "hardnening" vs "hardening")

Correct it:
```nix
securityCenter.hardening.apparmor = true;  # Correct spelling
```

### Desired state not saving

**Symptom:** UI shows no desired state after refresh.

**Check:**

1. The desired endpoint:
   ```bash
   curl http://127.0.0.1:9270/api/desired
   ```

2. File permissions:
   ```bash
   sudo ls -la /var/lib/security-center/desired.json
   ```

3. Agent logs:
   ```bash
   journalctl -u security-center-agent | grep desired
   ```

**Solution:**
- Ensure agent has write permissions to `/var/lib/security-center`
- Check for disk space issues
- Restart the service:
  ```bash
  sudo systemctl restart security-center-agent
  ```

### High memory usage

The agent typically uses 20-30 MB. If it's higher:

1. Check for runaway processes:
   ```bash
   ps aux | grep security-center-agent
   ```

2. Monitor with systemd resource tracking:
   ```bash
   systemctl status security-center-agent
   systemctl show security-center-agent --property=MemoryCurrent
   ```

3. Check if systemd journal is bloated:
   ```bash
   journalctl --disk-usage
   ```

### UI is very slow to load

**Causes:**
- Firewall rules are complex (listening_ports parsing)
- Journal is large (auth failures parsing)
- System under heavy load

**Solutions:**

1. Reduce polling interval in UI (edit `app.js` if needed)
2. Clear old journal entries:
   ```bash
   sudo journalctl --vacuum=time=30d
   ```

3. Disable unused status collectors:
   ```nix
   securityCenter.visibility.journalAuthFailures = false;
   ```

### Profile.json not being created

**Symptom:** `/etc/security-center/profile.json` doesn't exist.

**Check:**
- Was the system rebuilt after enabling?
- Check activation errors:
  ```bash
  sudo nixos-rebuild test 2>&1 | grep -i error
  ```

**Solution:**
- Force rebuild:
  ```bash
  sudo nixos-rebuild switch --show-trace
  ```

## Debug mode

For more detailed logging:

```bash
# Start agent in foreground
sudo -u security-center ${pkgs.security-center-agent}/bin/security-center-agent \
  --port 9270 \
  --ui ${pkgs.security-center-ui} \
  --state-dir /var/lib/security-center

# In another terminal, test endpoints
curl -v http://127.0.0.1:9270/api/health
curl -v http://127.0.0.1:9270/api/status | jq .
```

## Getting help

1. Check this guide first
2. Review [USAGE.md](USAGE.md) and [ARCHITECTURE.md](ARCHITECTURE.md)
3. Check systemd logs: `journalctl -u security-center-agent`
4. Try reverting to baseline profile to isolate issues
5. File an issue on GitHub with:
   - Your NixOS version
   - `nixos-version`
   - Error messages from logs
   - Your configuration (without secrets)
