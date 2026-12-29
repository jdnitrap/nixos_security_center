{
  modulesPath,
  pkgs,
  ...
}:
{
  # Generic demo host for `nixos-rebuild build-vm --flake .#demo`.
  # No personal hostnames, fleets, or mesh services.
  imports = [ "${modulesPath}/virtualisation/qemu-vm.nix" ];

  networking.hostName = "security-center-demo";

  # Satisfy NixOS boot assertions for the VM image.
  boot.loader.grub.enable = true;
  boot.loader.grub.devices = [ "/dev/vda" ];
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  securityCenter = {
    enable = true;
    profile = "balanced";
    ui.enable = true;
    custom = {
      sshPort = 22;
      automaticUpdates = false;
    };
  };

  # OpenSSH on so SSH hardening options are meaningful in the demo.
  services.openssh.enable = true;

  users.users.demo = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    initialPassword = "demo";
  };

  services.getty.autologinUser = "demo";

  environment.systemPackages = with pkgs; [
    curl
    vim
    htop
    fastfetch
  ];

  # Test user for SSH testing
  users.users.testuser = {
    isNormalUser = true;
    hashedPassword = "*";
  };

  virtualisation = {
    memorySize = 2048;
    cores = 2;
    graphics = false;
  };

  system.stateVersion = "25.11";
}
