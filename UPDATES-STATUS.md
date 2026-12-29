# NixOS Security Center — Updates Status Details

The Updates panel shows your NixOS version and generation information. This document explains what you're seeing and how to stay up-to-date.

## NixOS version

**What:** Your current NixOS version (e.g., "25.11").

**Format:**
- **Major.Minor** (e.g., 25.11, 24.05)
- Major version changes annually (e.g., 24 → 25)
- Minor version for each release cycle

### How versions work

NixOS has two release tracks:
- **Stable** (e.g., 24.05) — Bug fixes and security updates only
- **Unstable** — Latest packages and features (rolling)

**Your flake.nix determines which you use:**

```nix
# Stable release
inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";

# Unstable (rolling)
inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
```

### Which to use?

**Stable (recommended):**
- Less frequent updates
- More testing before release
- Good for production systems
- Security patches backported

**Unstable:**
- Frequent updates
- Latest packages
- Good for personal machines
- More bugs possible

### Upgrading NixOS

To upgrade your release:

```nix
# Update flake.nix to new version
inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
```

Then:

```bash
nix flake update
sudo nixos-rebuild switch --flake .#myhost
```

**To stay on current version:**

```bash
nix flake update  # Fetches latest patches
sudo nixos-rebuild switch --flake .#myhost
```

## Generation number

**What:** The sequential number of your system configuration.

**Format:** Generation 1, 2, 3, etc.

### What is a generation?

Each time you run `nixos-rebuild switch`, NixOS creates a new "generation" of your system. This allows:
- Rollback if something breaks
- Multiple versions available at boot
- History of configurations

### Why generations matter

```bash
# List your generations
nix-env -p /nix/var/nix/profiles/system --list-generations

# Output:
#  41   2026-12-28 09:15 (current)
#  40   2026-12-27 15:22
#  39   2026-12-25 11:00
#  ...
```

**Each entry is a generation:**
- Number (41, 40, 39, ...)
- Date/time
- Note (current)

### Booting an old generation

If your latest change breaks something:

1. Reboot your system
2. At GRUB menu, select "NixOS - Version X Generation Y"
3. Choose an older generation to boot
4. Fix your config
5. Rebuild with `nixos-rebuild switch`

### Cleaning up old generations

Old generations use disk space. To keep only recent ones:

```bash
# Keep only last 7 generations
nix-collect-garbage -d --max-freed 100G
```

Or automatically:

```nix
nix.gc = {
  automatic = true;
  dates = "weekly";
  options = "--delete-older-than 30d";
};
```

## Security implications

**Staying up-to-date is important:**
- Bug fixes prevent exploits
- Security patches close vulnerabilities
- Old versions accumulate unpatched issues

**Updates require rebuilds:**
Unlike traditional Linux, NixOS doesn't have incremental updates. Each `nixos-rebuild switch` rebuilds everything needed. This means:
- Downtime is minimal (seconds during the switch)
- Changes are atomic (fully committed or rolled back)
- Very safe compared to traditional updates

## Best practices

1. **Automatic updates (optional):**
   ```nix
   system.autoUpgrade.enable = true;
   system.autoUpgrade.allowReboot = false;  # Manual reboot
   ```

2. **Weekly rebuilds:**
   ```bash
   # Cron job or manual weekly
   cd /path/to/config && nix flake update && sudo nixos-rebuild switch
   ```

3. **Monitor for security issues:**
   ```bash
   # Check NixOS releases for CVEs
   # Subscribe to NixOS security mailing list
   ```

4. **Test before production:**
   ```bash
   # Try on a test machine first
   # Or use generations to rollback if needed
   ```

## Troubleshooting

### "Network connection failed" during update

You need internet to fetch new packages:

```bash
# Check internet connection
ping github.com

# If blocked, check firewall
sudo nft list ruleset | grep 443
```

### Generation number is very high

That's normal if you rebuild frequently. It's just counting how many times you've run `nixos-rebuild switch`.

To reset generation count (advanced):

```bash
# Clean out old generations
nix-collect-garbage -d
```

### I want to stay on an old version

```nix
# Lock to specific version
inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
# Don't run "nix flake update"
```

This freezes your version until you manually update `flake.nix`.

### Rollback didn't work

If you can't boot an old generation:

1. Boot into a rescue USB
2. Mount your root filesystem
3. Edit /boot/grub/grub.cfg to point to working generation
4. Rebuild with working `configuration.nix`

### Why are updates so large?

NixOS rebuilds everything that depends on changed packages. This means:
- One package update can trigger many rebuilds
- Downloads can be large (500 MB+ for major updates)
- Build times can be slow on first machine

**Mitigation:**
- Use binary cache (reduces build time)
- Update less frequently if bandwidth-constrained
- Schedule updates for high-bandwidth times

## See also

- [USAGE.md](USAGE.md) — Configuration guide
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — Common issues
- NixOS Manual: Upgrading
- NixOS Security Advisories: https://github.com/NixOS/nixpkgs/security
