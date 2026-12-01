{ config, lib, ... }:

let
  cfg = config.custom.beszelAgent;
  port = 45876;
in
{
  options.custom.beszelAgent = {
    interfaces = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "br0" ];
      description = "Interfaces that may reach the Beszel agent. Empty means any interface.";
    };
  };

  config = {
    # Beszel monitoring agent (native NixOS service, opt-in)
    # Docker monitoring works only when virtualisation.docker.enable is set on the host.
    services.beszel.agent = {
      enable = true;
      environmentFile = "/var/lib/secrets/beszel_token";
      environment = {
        LISTEN = toString port;
        HUB_URL = "http://jason:8090";
        DISABLE_SSH = "true";
        SKIP_GPU = true;
        KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBpOOYjkDYuZVd9/WMHlqt/pzf/9FfOuobGRbEw281aN";
      };
    };

    # Open system-wide port in firewall by default, unless an interface is provided
    networking.firewall = lib.mkMerge [
      (lib.mkIf (cfg.interfaces == [ ]) {
        allowedTCPPorts = [ port ];
      })
      (lib.mkIf (cfg.interfaces != [ ]) {
        interfaces = lib.genAttrs cfg.interfaces (_: {
          allowedTCPPorts = [ port ];
        });
      })
    ];

    assertions = [
      {
        assertion = !(config.virtualisation.oci-containers.containers ? beszel-agent);
        message = "beszel-agent-native conflicts with the beszel-agent container module. Import the modules individually and leave out beszel-agent.";
      }
    ];
  };
}
