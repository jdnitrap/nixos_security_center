# Example NixOS configuration for non-flake users
#
# Install NixOS Security Center and use this snippet in your configuration.nix

{ pkgs, ... }:

{
  imports = [
    # Import the security center module
    # Option 1: From GitHub (requires downloading manually)
    # ./nixos_security_center/modules

    # Option 2: Vendored in your config repo
    ./modules/security-center.nix
  ];

  # Configure Security Center
  securityCenter = {
    enable = true;

    # Choose a profile: baseline, balanced, hardened
    # See USAGE.md for details on each profile
    profile = "balanced";

    # Enable the web dashboard
    ui.enable = true;
    ui.port = 9270;

    # Override specific settings per profile
    hardening.sshPasswordAuth = false;
    hardening.sshRootLogin = false;

    # Configure custom options
    custom.sshPort = 22;
    custom.automaticUpdates = false;
  };

  # Essential system settings
  system.stateVersion = "25.11";

  # Your other configuration...
  boot.loader.grub.enable = true;
  networking.hostName = "myhost";
}
