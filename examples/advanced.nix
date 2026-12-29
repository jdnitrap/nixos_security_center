# Advanced Security Center configuration
#
# For experienced users who want fine-grained control.
# This shows how to override multiple options and integrate with other configs.

{ config, lib, pkgs, ... }:

{
  securityCenter = {
    enable = true;
    profile = "hardened";
    ui = {
      enable = true;
      port = 9270;
      openFirewall = false;
    };

    # Network customization
    network.firewallEnable = true;

    # Hardening customization
    hardening = {
      apparmor = true;
      auditd = true;
      fail2ban = true;
      strictSysctl = true;
      sshPasswordAuth = false;
      sshRootLogin = false;
    };

    # Custom settings
    custom = {
      sshPort = 2222;  # Non-standard SSH port
      automaticUpdates = false;
    };

    # Optional: visibility settings
    visibility.journalAuthFailures = true;
    identity.reportSecureBoot = true;
  };

  # Complementary SSH configuration
  services.openssh = {
    enable = true;
    openFirewall = false;  # We'll open it in firewall below
    # SSH settings are managed by securityCenter
  };

  # Firewall rules coordinated with Security Center
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 2222 ];  # SSH on custom port
    allowedUDPPorts = [ ];
    # Everything else blocked by default (balanced approach)
  };

  # Journald configuration for better auditd integration
  services.journald.extraConfig = ''
    Storage=persistent
    RuntimeMaxUse=512M
    SystemMaxUse=2G
  '';

  # Optional: fail2ban customization
  services.fail2ban = lib.mkIf config.securityCenter.hardening.fail2ban {
    enable = true;
    bantime-increment.enable = true;
    jails.sshd = {
      settings = {
        enabled = true;
        port = "2222";
        logpath = "%(sshd_log)s";
        backend = "%(sshd_backend)s";
        maxretry = 3;
      };
    };
  };

  # AppArmor profile customization (if enabled)
  security.apparmor.enable = config.securityCenter.hardening.apparmor;

  # Optional: Enable auditd rules beyond defaults
  security.auditd.enable = config.securityCenter.hardening.auditd;

  # System logging
  environment.systemPackages = with pkgs; [ vim htop curl ];
}
