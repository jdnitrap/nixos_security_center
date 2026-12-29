# Production server configuration with hardened security
#
# Use this for production VPS or bare-metal servers.
# SSH access via keys only, full hardening enabled.

{ ... }:

{
  securityCenter = {
    enable = true;
    profile = "hardened";
    ui.enable = true;

    # Allow SSH for server management
    hardening.sshPasswordAuth = false;  # Keys only
    hardening.sshRootLogin = false;

    custom = {
      sshPort = 22;  # Change to 2222 or similar to reduce SSH noise
      automaticUpdates = false;  # Keep control; prefer manual rebuilds
    };
  };

  # SSH is essential for server
  services.openssh = {
    enable = true;
    openFirewall = true;
    # SSH settings are managed by securityCenter
  };

  # Firewall recommended for servers
  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 22 80 443 ];

  # Logging and audit
  services.journald.extraConfig = ''
    Storage=persistent
    RuntimeMaxUse=100M
    SystemMaxUse=1G
  '';
}
