{ config, lib, pkgs, ... }:

let
  cfg = config.custom.prometheusExporters;
in
{
  options.custom.prometheusExporters = {
    interfaces = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "br0" ];
      description = "Interfaces that may reach the exporters. Empty means any interface.";
    };
  };

  config = {
    services.prometheus.exporters.node = {
      enable = true;

      # Standard Prometheus Node Exporter port
      port = 9100;

      # Useful metrics for a general-purpose server
      enabledCollectors = [
        "systemd"
        "textfile"
      ];
    };

    networking.firewall = lib.mkMerge [
      (lib.mkIf (cfg.interfaces == [ ]) {
        allowedTCPPorts = [ config.services.prometheus.exporters.node.port ];
      })
      (lib.mkIf (cfg.interfaces != [ ]) {
        interfaces = lib.genAttrs cfg.interfaces (_: {
          allowedTCPPorts = [ config.services.prometheus.exporters.node.port ];
        });
      })
    ];
  };
}
