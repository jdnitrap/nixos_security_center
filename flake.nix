{
  description = "NixOS Security Center — module + local control panel for any NixOS host";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      nixosModules.default = import ./modules;
      nixosModules.security-center = self.nixosModules.default;

      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          agent = pkgs.callPackage ./packages/agent { };
          ui = pkgs.callPackage ./packages/ui { };
          launcher = pkgs.writeShellApplication {
            name = "security-center-ui";
            runtimeInputs = [
              pkgs.xdg-utils
              agent
            ];
            text = ''
              # Ensure agent is reachable; user units may already run it.
              if ! ${pkgs.curl}/bin/curl -fsS http://127.0.0.1:9270/api/health >/dev/null 2>&1; then
                echo "security-center-agent does not appear to be running on 127.0.0.1:9270" >&2
                echo "Enable securityCenter.ui.enable in your NixOS config and rebuild." >&2
              fi
              xdg-open "http://127.0.0.1:9270/" >/dev/null 2>&1 || true
              echo "Open http://127.0.0.1:9270/ in a browser"
            '';
          };
        in
        {
          inherit agent ui;
          default = pkgs.symlinkJoin {
            name = "nixos-security-center";
            paths = [
              agent
              ui
              launcher
            ];
          };
        }
      );

      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          module-eval = pkgs.testers.nixosTest {
            name = "security-center-module";
            nodes.machine =
              { ... }:
              {
                imports = [ self.nixosModules.default ];
                securityCenter.enable = true;
                securityCenter.profile = "balanced";
                securityCenter.ui.enable = true;
                users.users.alice = {
                  isNormalUser = true;
                  extraGroups = [ "wheel" ];
                };
                virtualisation.memorySize = 1024;
              };
            testScript = ''
              machine.wait_for_unit("multi-user.target")
              machine.wait_for_unit("security-center-agent.service")
              machine.succeed("curl -fsS http://127.0.0.1:9270/api/health")
              machine.succeed("curl -fsS http://127.0.0.1:9270/api/status | grep -q firewall")
            '';
          };

          profile-baseline = pkgs.testers.nixosTest {
            name = "security-center-baseline-profile";
            nodes.machine =
              { ... }:
              {
                imports = [ self.nixosModules.default ];
                securityCenter.enable = true;
                securityCenter.profile = "baseline";
                securityCenter.ui.enable = true;
                virtualisation.memorySize = 1024;
              };
            testScript = ''
              machine.wait_for_unit("multi-user.target")
              machine.succeed("curl -fsS http://127.0.0.1:9270/api/status | grep -q baseline")
            '';
          };

          profile-hardened = pkgs.testers.nixosTest {
            name = "security-center-hardened-profile";
            nodes.machine =
              { ... }:
              {
                imports = [ self.nixosModules.default ];
                securityCenter.enable = true;
                securityCenter.profile = "hardened";
                securityCenter.ui.enable = true;
                virtualisation.memorySize = 1024;
              };
            testScript = ''
              machine.wait_for_unit("multi-user.target")
              machine.succeed("curl -fsS http://127.0.0.1:9270/api/status | grep -q hardened")
            '';
          };
        }
      );

      nixosConfigurations.demo = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          self.nixosModules.default
          ./nixos/demo.nix
        ];
      };

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-rfc-style);

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            buildInputs = with pkgs; [
              nixfmt-rfc-style
              nix-output-monitor
              python3
              python3Packages.pytest
              python3Packages.black
              python3Packages.ruff
            ];
            shellHook = ''
              echo "NixOS Security Center dev shell"
              echo "Run: nix flake check         (validate flake)"
              echo "Run: nix build .#default      (build packages)"
              echo "Run: nixos-rebuild build-vm --flake .#demo  (build demo VM)"
            '';
          };
        }
      );
    };
}
