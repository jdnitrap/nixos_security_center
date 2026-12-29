{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.securityCenter;
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    mkDefault
    mkMerge
    types
    ;

  profileDefaults = {
    baseline = {
      network.firewallEnable = true;
      hardening.apparmor = false;
      hardening.auditd = false;
      hardening.fail2ban = false;
      hardening.strictSysctl = false;
      hardening.sshPasswordAuth = false;
      hardening.sshRootLogin = false;
      custom.sshPort = 22;
      custom.automaticUpdates = false;
    };
    balanced = {
      network.firewallEnable = true;
      hardening.apparmor = true;
      hardening.auditd = false;
      hardening.fail2ban = true;
      hardening.strictSysctl = false;
      hardening.sshPasswordAuth = false;
      hardening.sshRootLogin = false;
      custom.sshPort = 22;
      custom.automaticUpdates = false;
    };
    hardened = {
      network.firewallEnable = true;
      hardening.apparmor = true;
      hardening.auditd = true;
      hardening.fail2ban = true;
      hardening.strictSysctl = true;
      hardening.sshPasswordAuth = false;
      hardening.sshRootLogin = false;
      custom.sshPort = 22;
      custom.automaticUpdates = false;
    };
  };

  selected = profileDefaults.${cfg.profile};

  stateDir = "/var/lib/security-center";
  desiredFile = "${stateDir}/desired.json";

  agentPkg = pkgs.callPackage ../packages/agent { };
  uiPkg = pkgs.callPackage ../packages/ui { };
in
{
  options.securityCenter = {
    enable = mkEnableOption "NixOS Security Center module and posture";

    profile = mkOption {
      type = types.enum [
        "baseline"
        "balanced"
        "hardened"
      ];
      default = "balanced";
      description = "Curated security posture. Individual options below override the profile.";
    };

    ui = {
      enable = mkEnableOption "local Security Center agent and UI (localhost only)";
      port = mkOption {
        type = types.port;
        default = 9270;
        description = "Localhost port for the security-center agent and UI.";
      };
      openFirewall = mkOption {
        type = types.bool;
        default = false;
        description = "Do not open this port on the host firewall. The agent binds to 127.0.0.1 only.";
      };
    };

    network = {
      firewallEnable = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Enable networking.firewall. null = use profile default.";
      };
    };

    hardening = {
      apparmor = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Enable AppArmor. null = use profile default.";
      };
      auditd = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Enable auditd. null = use profile default.";
      };
      fail2ban = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Enable fail2ban. null = use profile default.";
      };
      strictSysctl = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Apply a small set of hardening sysctls. null = use profile default.";
      };
      sshPasswordAuth = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Allow SSH password authentication. null = use profile default (false).";
      };
      sshRootLogin = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Allow SSH root login. null = use profile default (false).";
      };
    };

    updates = {
      showGenerationInfo = mkOption {
        type = types.bool;
        default = true;
        description = "Expose generation / nixos-version info to the local agent.";
      };
    };

    identity = {
      reportSecureBoot = mkOption {
        type = types.bool;
        default = true;
        description = "Report Secure Boot / TPM presence to the local agent (no secrets).";
      };
    };

    visibility = {
      journalAuthFailures = mkOption {
        type = types.bool;
        default = true;
        description = "Allow the agent to summarize recent authentication failures from the journal.";
      };
    };

    custom = {
      sshPort = mkOption {
        type = types.port;
        default = 22;
        description = "SSH port for the host.";
      };
      automaticUpdates = mkOption {
        type = types.bool;
        default = false;
        description = "Enable automatic system updates.";
      };
    };
  };

  config = mkIf cfg.enable (
    let
      firewallEnable =
        if cfg.network.firewallEnable != null then
          cfg.network.firewallEnable
        else
          selected.network.firewallEnable;
      apparmor =
        if cfg.hardening.apparmor != null then cfg.hardening.apparmor else selected.hardening.apparmor;
      auditd = if cfg.hardening.auditd != null then cfg.hardening.auditd else selected.hardening.auditd;
      fail2ban =
        if cfg.hardening.fail2ban != null then cfg.hardening.fail2ban else selected.hardening.fail2ban;
      strictSysctl =
        if cfg.hardening.strictSysctl != null then
          cfg.hardening.strictSysctl
        else
          selected.hardening.strictSysctl;
      sshPasswordAuth =
        if cfg.hardening.sshPasswordAuth != null then
          cfg.hardening.sshPasswordAuth
        else
          selected.hardening.sshPasswordAuth;
      sshRootLogin =
        if cfg.hardening.sshRootLogin != null then
          cfg.hardening.sshRootLogin
        else
          selected.hardening.sshRootLogin;
    in
    mkMerge [
      {
        networking.firewall.enable = mkDefault firewallEnable;

        security.apparmor.enable = mkDefault apparmor;

        security.auditd.enable = mkDefault auditd;

        services.fail2ban.enable = mkDefault fail2ban;

        services.openssh.enable = true;
        services.openssh.ports = [ cfg.custom.sshPort ];
        services.openssh.settings = {
          PasswordAuthentication = mkDefault sshPasswordAuth;
          PermitRootLogin = mkDefault (if sshRootLogin then "yes" else "no");
          X11Forwarding = false;
          AllowAgentForwarding = false;
          AllowTcpForwarding = false;
          Compression = false;
          ClientAliveInterval = 300;
          ClientAliveCountMax = 2;
        };

        system.autoUpgrade.enable = cfg.custom.automaticUpdates;
        system.autoUpgrade.allowReboot = false;

        environment.etc."security-center/profile.json".text = builtins.toJSON {
          profile = cfg.profile;
          network.firewallEnable = firewallEnable;
          hardening = {
            inherit
              apparmor
              auditd
              fail2ban
              strictSysctl
              sshPasswordAuth
              sshRootLogin
              ;
          };
          updates.showGenerationInfo = cfg.updates.showGenerationInfo;
          identity.reportSecureBoot = cfg.identity.reportSecureBoot;
          visibility.journalAuthFailures = cfg.visibility.journalAuthFailures;
          ui.port = cfg.ui.port;
        };
      }

      (mkIf strictSysctl {
        boot.kernel.sysctl = {
          "kernel.kptr_restrict" = lib.mkForce 2;
          "kernel.dmesg_restrict" = mkDefault 1;
          "kernel.unprivileged_bpf_disabled" = mkDefault 1;
          "kernel.unprivileged_userns_clone" = mkDefault 0;
          "kernel.yama.ptrace_scope" = mkDefault 2;
          "vm.mmap_min_addr" = mkDefault 65536;
          "net.ipv4.conf.all.rp_filter" = mkDefault 1;
          "net.ipv4.conf.default.rp_filter" = mkDefault 1;
          "net.ipv4.conf.all.accept_redirects" = mkDefault 0;
          "net.ipv4.conf.default.accept_redirects" = mkDefault 0;
          "net.ipv4.conf.all.secure_redirects" = mkDefault 0;
          "net.ipv4.conf.default.secure_redirects" = mkDefault 0;
          "net.ipv4.conf.all.send_redirects" = mkDefault 0;
          "net.ipv4.conf.default.send_redirects" = mkDefault 0;
          "net.ipv4.icmp_echo_ignore_all" = mkDefault 0;
          "net.ipv4.icmp_echo_ignore_broadcasts" = mkDefault 1;
          "net.ipv4.tcp_syncookies" = mkDefault 1;
          "net.ipv4.tcp_timestamps" = mkDefault 0;
          "net.ipv6.conf.all.accept_redirects" = mkDefault 0;
          "net.ipv6.conf.default.accept_redirects" = mkDefault 0;
          "net.ipv6.conf.all.accept_source_route" = mkDefault 0;
          "net.ipv6.conf.default.accept_source_route" = mkDefault 0;
          "net.ipv6.conf.all.accept_ra" = mkDefault 0;
          "net.ipv6.conf.default.accept_ra" = mkDefault 0;
          "fs.protected_hardlinks" = mkDefault 1;
          "fs.protected_symlinks" = mkDefault 1;
          "fs.protected_regular" = mkDefault 2;
          "fs.protected_fifos" = mkDefault 2;
        };
      })

      (mkIf cfg.ui.enable {
        assertions = [
          {
            assertion = !cfg.ui.openFirewall;
            message = "securityCenter.ui.openFirewall must stay false; the agent is localhost-only.";
          }
        ];

        environment.systemPackages = [
          agentPkg
          uiPkg
          (pkgs.writeShellApplication {
            name = "security-center-ui";
            runtimeInputs = [ pkgs.xdg-utils ];
            text = ''
              xdg-open "http://127.0.0.1:${toString cfg.ui.port}/" >/dev/null 2>&1 || true
              echo "Open http://127.0.0.1:${toString cfg.ui.port}/ in a browser"
            '';
          })
        ];

        users.users.security-center = {
          isSystemUser = true;
          group = "security-center";
          description = "NixOS Security Center agent";
        };
        users.groups.security-center = { };

        systemd.tmpfiles.rules = [
          "d ${stateDir} 0750 security-center security-center -"
          "f ${desiredFile} 0640 security-center security-center - {\"version\":1}"
        ];

        # Agent needs journal and some privileged status reads.
        security.polkit.extraConfig = ''
          polkit.addRule(function(action, subject) {
            if (subject.user == "security-center" &&
                action.id.indexOf("org.freedesktop.systemd1.") == 0) {
              return polkit.Result.YES;
            }
          });
        '';

        systemd.services.security-center-agent = {
          description = "NixOS Security Center local agent";
          wantedBy = [ "multi-user.target" ];
          after = [ "network.target" ];
          serviceConfig = {
            ExecStart = "${agentPkg}/bin/security-center-agent --port ${toString cfg.ui.port} --ui ${uiPkg} --state-dir ${stateDir}";
            User = "security-center";
            Group = "security-center";
            Restart = "on-failure";
            RestartSec = 3;
            # Localhost-only service; still keep a tight sandbox.
            NoNewPrivileges = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            ReadWritePaths = [ stateDir ];
            BindReadOnlyPaths = [
              "/etc/security-center"
              "/run/current-system"
              "/nix/var/nix/profiles"
            ];
            SupplementaryGroups = [
              "systemd-journal"
            ];
            AmbientCapabilities = "";
            CapabilityBoundingSet = "";
            RestrictAddressFamilies = [
              "AF_UNIX"
              "AF_INET"
              "AF_INET6"
              "AF_NETLINK"
            ];
          };
        };
      })
    ]
  );
}
