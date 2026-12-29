# Desktop configuration with balanced security and UI
#
# Use this as a reference for your desktop machine.
# Customize securityCenter options as needed.

{ ... }:

{
  securityCenter = {
    enable = true;
    profile = "balanced";
    ui.enable = true;

    # Customize settings below profile
    hardening = {
      strictSysctl = false;  # Avoid performance impact on desktop
      auditd = false;        # Not needed for desktop
    };

    custom = {
      sshPort = 22;
      automaticUpdates = false;
    };
  };

  # Recommended complementary settings for desktop
  services.openssh.enable = false;  # SSH not needed on desktop
  networking.firewall.enable = true;

  # Allow rebuilding without sudo for wheel group
  security.sudo.wheelNeedsPassword = false;
}
