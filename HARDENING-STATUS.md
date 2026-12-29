# NixOS Security Center — Hardening Status Details

The Hardening panel shows your security profile and the status of hardening features. This document explains each one.

## Profile

Your chosen security profile:
- **baseline** — Minimal hardening; firewall + SSH only
- **balanced** — Recommended; firewall + SSH + AppArmor + fail2ban
- **hardened** — Maximum security; all features + strict sysctls + auditd

The profile is **declarative**; it's set in your NixOS config:

```nix
securityCenter.profile = "balanced";
```

Rebuild to change:

```bash
sudo nixos-rebuild switch
```

## AppArmor

**What:** Mandatory access control (MAC) system. Restricts what programs can do.

**Status:**
- **Configured** — Enabled in your profile/config
- **Active** — Running and enforcing policies right now

### Why both need to be true

- **Configured but not active** — AppArmor is enabled in config but hasn't loaded (may be unsupported on this system, e.g., some VMs)
- **Not configured but active** — Unlikely; means another system enabled it

### If AppArmor doesn't work

Some systems don't support AppArmor:
- Some container/VM environments
- Systems without kernel module support

**Fix:** Disable it for your system:

```nix
securityCenter.hardening.apparmor = false;
```

The module has defaults; you can override:

```nix
securityCenter.profile = "balanced";
securityCenter.hardening.apparmor = false;  # Disable even though profile enables it
```

## Auditd

**What:** Audit daemon. Logs system calls and security events for review.

**Status:**
- **Configured** — Enabled in your profile
- **Active** — Running right now

### Why enable it?

- Compliance requirements (you need an audit trail)
- Security investigation (find what went wrong)
- Hardened profile best practice

### If auditd slows your system

Auditd logs a **lot** of data. On systems under heavy load, consider:
- Running it on hardened systems only (high security need)
- Rotating audit logs frequently
- Reviewing logs regularly

To disable:

```nix
securityCenter.hardening.auditd = false;
```

### Reviewing audit logs

```bash
# See recent audit events
sudo ausearch -k apparmor | tail -20

# See all audit events
sudo journalctl -u auditd -n 50
```

## fail2ban

**What:** Intrusion prevention system. Monitors logs for attack patterns (e.g., SSH password brute-force) and temporarily blocks offenders.

**Status:**
- **Configured** — Enabled in your profile
- **Active** — Running right now

### How it protects you

1. Monitors sshd logs for failed login attempts
2. After 3-5 failures, blocks that IP for a period (default: 10 minutes)
3. Prevents brute-force attacks on SSH

### Why might it not be active?

- You disabled SSH (`services.openssh.enable = false`)
- No jails are configured (needs at least one service to monitor)
- Service crashed (unlikely; check logs)

### If fail2ban blocks you

If you're locked out:

```bash
# Check if your IP is blocked
sudo fail2ban-client status sshd

# Unblock yourself
sudo fail2ban-client set sshd unbanip YOUR_IP_ADDRESS
```

### Customizing fail2ban

```nix
services.fail2ban = {
  enable = true;
  jails.sshd.settings = {
    enabled = true;
    maxretry = 5;  # 5 failures before blocking
    findtime = 600;  # In this 10-minute window
    bantime = 3600;  # Block for 1 hour
  };
};
```

## SSH hardening

**What:** Restrictions on SSH to prevent common attacks.

**Settings:**
- **PasswordAuthentication** — Allow SSH with passwords? (default: false = use keys only)
- **PermitRootLogin** — Allow direct root login over SSH? (default: false)

### Why disable passwords?

- Key-based authentication is more secure
- No brute-force risk (keys are mathematically hard to guess)
- Best practice for all servers

### If you need passwords

For testing or specific use cases:

```nix
securityCenter.hardening.sshPasswordAuth = true;
```

Then rebuild and log in with password. **Don't leave this on in production.**

### If you need root login

Normally, don't allow root login. Instead:
- Log in as a regular user
- Use `sudo` to run privileged commands

If you must allow root login:

```nix
securityCenter.hardening.sshRootLogin = true;
```

**Caution:** This increases attack surface.

## Strict sysctls

**What:** Kernel parameter tuning for security.

**Settings applied** (when enabled):
- Disable various kernel pointer leaks
- Restrict unprivileged namespace creation
- Harden network stack (disable redirects, enable SYN cookies)
- Restrict file system access

### Performance impact

Strict sysctls may **slightly** slow:
- Process creation (unprivileged_userns_clone disabled)
- Network performance (additional checks)

Impact is usually minimal (<5% on typical systems).

### If strict sysctls break your software

Disable them:

```nix
securityCenter.hardening.strictSysctl = false;
```

Then rebuild. If your software still doesn't work, file an issue with the software upstream; they should support these security features.

### Viewing current sysctls

```bash
# See all security-related sysctls
sysctl -a | grep -E "(kptr|dmesg|bpf|yama|mmap|rp_filter|tcp_syncookies|protected)"
```

## Status interpretation

### All features configured and active

✅ You're in great shape. Your hardening profile is working correctly.

### Some features configured but not active

⚠️ Check why. Common reasons:
- System doesn't support the feature (e.g., AppArmor in a VM)
- Service crashed (check logs)
- Configuration syntax error

### Features not configured

ℹ️ You chose not to enable them (they're not in your profile). That's fine if intentional.

## Profile recommendations

### For a desktop

```nix
securityCenter.profile = "balanced";
securityCenter.hardening.strictSysctl = false;  # Desktop doesn't need strict sysctls
securityCenter.hardening.auditd = false;  # Auditd overhead not needed
```

### For a server

```nix
securityCenter.profile = "hardened";
securityCenter.hardening.sshPasswordAuth = false;  # Keys only
securityCenter.hardening.sshRootLogin = false;  # Always require sudo
```

### For a development machine

```nix
securityCenter.profile = "baseline";  # Minimal hardening
securityCenter.hardening.sshPasswordAuth = true;  # Allow passwords for local testing
```

## Troubleshooting

### AppArmor not loading

Check kernel support:

```bash
cat /sys/module/apparmor/parameters/enabled
# 1 = supported, 0 or not found = not supported
```

If not supported, disable it:

```nix
securityCenter.hardening.apparmor = false;
```

### fail2ban not working

Check SSH service:

```bash
systemctl is-active sshd
systemctl status fail2ban
```

Check logs:

```bash
journalctl -u fail2ban -n 30
journalctl -u sshd -n 30
```

### SSH connection refused

Check SSH is running:

```bash
sudo systemctl restart sshd
```

If you disabled password auth and lost your key:
- Use a TTY or console access to log in locally
- Then re-add your SSH key or re-enable passwords temporarily

## See also

- [USAGE.md](USAGE.md) — Configuration guide
- [NETWORK-STATUS.md](NETWORK-STATUS.md) — Firewall details
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — Common issues
