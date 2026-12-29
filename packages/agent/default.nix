{ lib, python3, writeShellApplication, iproute2, systemd, coreutils, gnugrep, gnused, util-linux }:
let
  pythonEnv = python3.withPackages (_ps: [ ]);
  agentPy = ./security_center_agent.py;
in
writeShellApplication {
  name = "security-center-agent";
  runtimeInputs = [
    pythonEnv
    iproute2
    systemd
    coreutils
    gnugrep
    gnused
    util-linux
  ];
  text = ''
    exec ${pythonEnv}/bin/python3 ${agentPy} "$@"
  '';
}
