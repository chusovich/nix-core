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
      description = "Interfaces that may reach the exporters. Empty means no exporter ports are opened.";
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

    networking.firewall.interfaces = lib.genAttrs cfg.interfaces (_: {
      allowedTCPPorts = [ config.services.prometheus.exporters.node.port ];
    });
  };
}
