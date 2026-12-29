# Example flake configuration using NixOS Security Center
#
# Save as flake.nix in your NixOS config directory, then:
#   nix flake update
#   nixos-rebuild switch --flake .#myhost

{
  description = "My NixOS configuration with Security Center";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-security-center.url = "github:jdnitrap/nixos_security_center";
  };

  outputs =
    { self, nixpkgs, nixos-security-center }:
    {
      nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hardware-configuration.nix
          ./configuration.nix

          # Add security center module
          nixos-security-center.nixosModules.default

          # Configure it
          {
            securityCenter = {
              enable = true;
              profile = "balanced";
              ui.enable = true;
            };
          }
        ];
      };
    };
}
