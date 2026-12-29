# NixOS Security Center — Visibility Status Details

The Visibility panel shows audit and intrusion detection status plus recent authentication failures. This document explains what you're seeing.

## Auditd status

**What:** Audit daemon. Logs security events for review and compliance.

**Status:**
- **Active** — Auditd is running right now
- **Configured** — Enabled in your profile

### Why both matter

- **Configured but not active** — Enabled in config but hasn't started yet
- **Active but not configured** — Running but wasn't expected (unusual)

### What auditd logs

- System calls (filtered for security-relevant ones)
- File access and changes
- Process execution
- Authentication attempts
- Capability use

### Reviewing auditd logs

```bash
# See recent auditd events
journalctl -u auditd -n 50

# See audit events by type
ausearch -k apparmor  # AppArmor denials
ausearch -k exec  # Execution of programs
ausearch -t SYSTEM_BOOT  # Boot events

# Full audit search
journalctl SYSLOG_IDENTIFIER=kernel | grep audit
```

### Performance impact

Auditd logs a lot. On busy systems, it can:
- Use CPU for filtering and writing logs
- Fill up disk space quickly
- Slow SSH logins (especially with fail2ban)

**Mitigation:**
- Rotate logs: `journalctl --vacuum=time=30d`
- Run only on critical systems
- Consider running in "balanced" profile instead of "hardened"

### Disabling auditd

If you don't need it:

```nix
securityCenter.hardening.auditd = false;
```

## fail2ban status

**What:** Intrusion prevention system. Monitors logs for attack patterns and blocks offenders.

**Status:**
- **Active** — fail2ban is running right now
- **Configured** — Enabled in your profile

### What fail2ban protects

By default, fail2ban monitors:
- SSH login attempts (sshd)
- HTTP basic auth (if Apache is running)

After too many failures, it **blocks that IP address** temporarily.

### Example: SSH protection

```
1. Attacker tries SSH password 1,000 times in rapid succession
2. fail2ban sees failures and identifies the source IP
3. After 3-5 failures, fail2ban blocks that IP for 10 minutes
4. Attacker can't connect during the block window
```

### Viewing fail2ban status

```bash
# See all jails (services being monitored)
sudo fail2ban-client status

# See sshd jail status
sudo fail2ban-client status sshd

# See which IPs are blocked
sudo fail2ban-client set sshd status | grep "Banned IP"
```

### If you're locked out

If fail2ban blocked your IP:

```bash
# Check if you're blocked
sudo fail2ban-client status sshd | grep YOUR_IP

# Unblock yourself
sudo fail2ban-client set sshd unbanip YOUR_IP
```

### Customizing fail2ban

```nix
services.fail2ban = {
  enable = true;
  jails.sshd.settings = {
    enabled = true;
    maxretry = 5;  # Block after 5 failures
    findtime = 600;  # In this 10-minute window
    bantime = 3600;  # Block for 1 hour
  };
};
```

## Recent authentication failures

**What:** A log of SSH login failures from the last 24 hours.

**Shows:** Up to 15 recent failures (the system log may contain more).

### Why this matters

Authentication failures can indicate:
- Failed legitimate login attempts (typos, forgotten passwords)
- Brute-force attacks (many failures from one IP)
- Compromised credentials (someone else trying your account)

### Reading the log

Each line shows (most recent first):
```
Nov 29 14:23:45 hostname sshd[1234]: Failed password for user alice from 192.168.1.5 port 54321
```

**Components:**
- **Timestamp** — When the failure happened
- **Hostname** — Source machine
- **Process** — sshd (SSH daemon)
- **Message** — What failed and details

### Analyzing patterns

**Legitimate failures (expected):**
- One or two per day from known IPs
- Usually from your own attempts (typos)
- Errors like "Invalid user" (trying wrong usernames)

**Suspicious patterns:**
- Dozens of failures in a short time
- Failures from unknown IPs
- Attempts on many different usernames
- Failures at odd hours (unlikely legitimate)

### If you see suspicious activity

1. **Check if it's yours:**
   ```bash
   # Did you try to SSH recently?
   # Is 192.168.1.5 a known IP?
   ```

2. **Check fail2ban blocked them:**
   ```bash
   sudo fail2ban-client status sshd
   ```

3. **If concerned:**
   - Verify SSH keys are secure
   - Check if credentials were leaked elsewhere
   - Consider rotating SSH keys
   - Enable Fail2ban (or stricter settings)

## Security implications

**Visibility is defensive.** By monitoring:
- Audit logs — You can detect compromises after they happen
- Login failures — You can spot attack attempts
- fail2ban — You automatically block brute-force attacks

**What you should do:**
1. Review logs periodically (daily for servers)
2. Alert on suspicious patterns
3. Investigate unexpected failures
4. Act quickly if you spot an attack

## Best practices

1. **Enable fail2ban** on systems accepting SSH connections
2. **Monitor audit logs** on critical systems
3. **Review auth failures** weekly at minimum
4. **Alert on anomalies** (many failures from one IP, etc.)

## Troubleshooting

### fail2ban not working

Check SSH is running:
```bash
systemctl is-active sshd
systemctl is-active fail2ban
```

Check logs:
```bash
journalctl -u fail2ban -n 20
journalctl -u sshd -n 20
```

### No recent auth failures shown

Either:
- No SSH login attempts (expected if SSH is closed off)
- All login attempts succeeded (good; means no attackers)
- Logs were rotated (older than 24 hours)

### Too many false alarms

If legitimate users are being blocked:

```nix
services.fail2ban.jails.sshd.settings.maxretry = 10;  # More lenient
```

Then rebuild:
```bash
sudo nixos-rebuild switch
```

### I want to see more details

```bash
# Full SSH log from systemd journal
journalctl -u sshd -n 500

# Or use auditd for more detail
ausearch -t USER_LOGIN

# See all network activity
journalctl -k | grep -i "connection"
```

## See also

- [HARDENING-STATUS.md](HARDENING-STATUS.md) — fail2ban details
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — Common issues
- NixOS manual: `security.auditd`, `services.fail2ban`
