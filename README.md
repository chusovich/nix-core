# nix-core
core nix modules for all my servers 

## Modules Included
- 📈 `beszel-agent`: monitoring agent (Docker container, opt-in; not in the default import)
- 📈 `beszel-agent-native`: monitoring agent as a native NixOS service (default import)
- 🕝 `common`: ssh, some common packages, admin user, ...
- 🐳 `docker`: everything is a container these days
- 🌐 `tailscale`: mesh network of choice
- 🤖 `ai`: OpenCode, since bots know best
- 🔥 `prometheus-exporters`: because knowledge is power 

The default import includes `beszel-agent-native`, `common`, `docker`, `prometheus-exporters`, and `tailscale`. The `ai` and `beszel-agent` modules are not imported by default and can be selected individually.

`beszel-agent` and `beszel-agent-native` conflict, since both use port 45876. To use `beszel-agent-native`, import the modules individually and leave out `beszel-agent`. An assertion fails the build if both are active.

## Example Flake
```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-core = {
      url = "github:chusovich/nix-core/v2026.11.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nix-core, ... }: {
    nixosConfigurations.MYHOST = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      modules = [
        nix-core.serverModules.default
        ./configuration.nix
      ];
    };
  };
}
```

## Prometheus exporters

The `prometheus-exporters` module runs the Node Exporter on port 9100. By default it opens that port on all interfaces. To limit it, set `custom.prometheusExporters.interfaces` to the network interfaces that may scrape it:

```nix
{
  custom.prometheusExporters.interfaces = [ "br0" ];
}
```

Use the interface name from `ip link` on the host. Each interface gets its own firewall rule for TCP port 9100, so the exporter is reachable only on those interfaces. To allow several, list them all:

```nix
{
  custom.prometheusExporters.interfaces = [ "eth0" "br0" ];
}
```

## Beszel agent (native)

The `beszel-agent-native` module listens on TCP port 45876. By default it opens that port on all interfaces. To limit it to specific interfaces, set `custom.beszelAgent.interfaces`, for example on a router:

```nix
{
  custom.beszelAgent.interfaces = [ "br0" ];
}
```

Use the interface name from `ip link` on the host. Each interface gets its own firewall rule for TCP port 45876. The hub must reach the agent through one of the listed interfaces.

## Secrets (host-local files)

The Tailscale and Beszel modules read secret files directly from each server. Their contents are not stored in this repository or embedded in the Nix store:

| Path | Read by | Contents |
| --- | --- | --- |
| `/var/lib/secrets/tailscale_auth_key` | `tailscale` (`services.tailscale.authKeyFile`) | Tailscale auth key as one plain line, without a `KEY=` prefix |
| `/var/lib/secrets/beszel_token` | `beszel-agent` and `beszel-agent-native` (loaded as an environment file) | One line: `TOKEN=<beszel agent token>` |

Both Beszel modules load `/var/lib/secrets/beszel_token` as an environment file, so the token never enters the Nix store. Other Beszel settings are set in the `environment` block of the module, not in a secret file.

### Set up a server

Create the directory on the server with root-only access:

```sh
sudo install -d -o root -g root -m 0700 /var/lib/secrets
```

Create empty, root-only files, then edit them with `sudoedit` so their contents are not passed as shell arguments:

```sh
sudo install -o root -g root -m 0400 /dev/null /var/lib/secrets/tailscale_auth_key
sudo install -o root -g root -m 0400 /dev/null /var/lib/secrets/beszel_token
sudoedit /var/lib/secrets/tailscale_auth_key
sudoedit /var/lib/secrets/beszel_token
```

Put the key in each file as described in the table above: `TOKEN=` for the Beszel file, and no `KEY=` prefix for the Tailscale file. Don't add extra lines.

Set ownership and permissions, then verify them:

```sh
sudo chown root:root /var/lib/secrets/tailscale_auth_key /var/lib/secrets/beszel_token
sudo chmod 0400 /var/lib/secrets/tailscale_auth_key /var/lib/secrets/beszel_token
sudo stat -c '%U:%G %a %n' /var/lib/secrets /var/lib/secrets/*
```

The directory should be `root:root` mode `700`; each file should be `root:root` mode `400`. Create the files before activating the NixOS configuration. Keep backups outside the Nix store and repository. Anyone with root access to the server can read these files.
