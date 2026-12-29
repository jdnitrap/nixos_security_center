# NixOS Security Center — Identity Status Details

The Identity panel shows system identity information: Secure Boot, TPM, and SSH host key fingerprint. This document explains each one.

## Secure Boot

**What:** Firmware verification that your system only boots signed code.

**Status:** Enabled, disabled, or unknown (not available on this system).

### Why enable Secure Boot?

Secure Boot prevents:
- Booting modified kernels
- Rootkits or bootkits that modify the boot process
- Firmware tampering

### When you can't enable Secure Boot

- Older systems (pre-2012 mostly have it)
- Some VMs/containers don't support it
- Some specific hardware configurations

**It's fine if unavailable.** This just means your hardware doesn't support it. If you have it, we recommend enabling it in BIOS/firmware settings.

## TPM (Trusted Platform Module)

**What:** A secure hardware chip that stores encryption keys and performs cryptographic operations.

**Status:** Present or absent.

### Why TPM matters

TPM enables:
- **Measured Boot** — System verifies the entire boot sequence
- **BitLocker/LUKS** — Full-disk encryption with hardware protection
- **FDE (Full-Disk Encryption)** — Secure recovery from hardware theft
- **Device attestation** — Prove your system is in a known good state

### When TPM is useful

- Laptops/mobile workstations (risk of theft)
- Systems handling sensitive data
- Compliance requirements (FIPS, etc.)

### When TPM is not critical

- Servers in a data center (physical security already controlled)
- Desktops in a secure environment
- Systems without sensitive data

### NixOS + TPM

NixOS can integrate with TPM for:
- LUKS encryption with TPM-sealed keys
- Measured boot attestation

If you have TPM and want to use it, see the NixOS manual on LUKS and TPM.

## SSH host key fingerprint

**What:** A short cryptographic hash of your SSH server's public key. Used to verify you're connecting to the right machine.

**Format:** Something like `SHA256:aBcD1234...xyz`

### Why show it?

When you SSH to a machine for the first time, SSH shows you this fingerprint and asks:

```
The authenticity of host 'example.com' can't be established.
ED25519 key fingerprint is SHA256:aBcD1234...
Are you sure you want to continue connecting (yes/no/[fingerprint])?
```

**What to do:** Type `yes` **only** if you can verify the fingerprint matches what the system administrator told you is correct.

### How to verify the fingerprint

1. The Security Center UI shows your host's fingerprint
2. You can compare it against what a trusted source tells you
3. If they match, the connection is secure

### Example

**On your NixOS machine, Security Center shows:**
```
ED25519 key fingerprint: SHA256:aBcD1234efgh5678ijkl9012mnop3456qrst
```

**Someone connecting via SSH for the first time sees:**
```
ED25519 key fingerprint is SHA256:aBcD1234efgh5678ijkl9012mnop3456qrst
```

**If they match:** ✅ Connection is secure; type `yes`.

**If they don't match:** ⚠️ Someone may be intercepting! Type `no` and investigate.

## Security implications

**Public knowledge:** SSH fingerprints are **not secret**. It's fine to share them (they're public keys anyway). The goal is to verify you're connecting to the **right** machine, not to keep them secret.

**Why this matters:**
- If you SSH to a machine without verifying the fingerprint, you could be connecting to an attacker's machine (Man-in-the-Middle attack)
- Once you verify once, SSH remembers the key and warns if it ever changes unexpectedly

## Best practices

1. **Secure Boot:** Enable if your system supports it
2. **TPM:** Use it for FDE if you have sensitive data on a laptop
3. **SSH fingerprint:** Verify it once when first connecting to a system

## Troubleshooting

### SSH fingerprint changed unexpectedly

This usually means:
- The SSH service was restarted and regenerated keys (unusual)
- Someone regenerated the host keys
- You're connecting to a different machine (check hostname)

**Check the connection:**
```bash
ssh-keyscan example.com | ssh-keygen -lf -
# Compare fingerprint with what you expect
```

**If the fingerprint is new:**
- Ask your system administrator if they regenerated keys
- If unexpected, do not proceed; it could be a security incident

### SSH key not found

If you don't see an SSH fingerprint in the Identity panel:
- SSH service is not running (`services.openssh.enable = false`)
- SSH hasn't generated keys yet (happens on first SSH start)
- Firewall is blocking SSH (expected; it's restrictive by default)

**To enable SSH:**
```nix
services.openssh.enable = true;
```

Then rebuild:
```bash
sudo nixos-rebuild switch
```

### I can't verify the fingerprint with anyone

That's okay. If you:
- Generated the system yourself
- Own the hardware
- Trust your environment

You're already in control.

Fingerprint verification is most important when:
- Connecting to remote servers
- Multiple people access the system
- You need to verify "this is the real server, not a fake"

## See also

- [USAGE.md](USAGE.md) — Configuration guide
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — Common issues
- NixOS manual: `security.acme`, `security.tpm2`
