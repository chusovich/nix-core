# nix-core
core nix modules for all my servers 

## Modules Included
- 📈 `beszel-agent`: monitoring agent
- 🕝 `common`: ssh, some common packages, admin user, ...
- 🐳 `docker`: everything is a container these days
- 🌐 `tailscale`: mesh network of choice
- 🤖 `ai`: OpenCode, since bots know best
- 🔥 `promethues-exporters`: because knowledge is power 

all modules are included by default, but can be selected individually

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

## Secrets (host-local files)

The Tailscale and Beszel modules read secret files directly from each server. Their contents are not stored in this repository or embedded in the Nix store:

| Path | Read by | Contents |
| --- | --- | --- |
| `/var/lib/secrets/tailscale_auth_key` | `tailscale` (`services.tailscale.authKeyFile`) | Tailscale auth key as one plain line, without a `KEY=` prefix |
| `/var/lib/secrets/beszel_token` | `beszel-agent` (`TOKEN_FILE`, bind-mounted into the container) | Beszel agent token only, as one plain line |

The Beszel container mounts `/var/lib/secrets/beszel_token` read-only, and `TOKEN_FILE` points at that path. Other Beszel settings are set in `modules/beszel-agent.nix`, not in a secret file.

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

Put only the key in each file, with no `KEY=` prefix and no trailing extra lines.

Set ownership and permissions, then verify them:

```sh
sudo chown root:root /var/lib/secrets/tailscale_auth_key /var/lib/secrets/beszel_token
sudo chmod 0400 /var/lib/secrets/tailscale_auth_key /var/lib/secrets/beszel_token
sudo stat -c '%U:%G %a %n' /var/lib/secrets /var/lib/secrets/*
```

The directory should be `root:root` mode `700`; each file should be `root:root` mode `400`. Create the files before activating the NixOS configuration. Keep backups outside the Nix store and repository. Anyone with root access to the server can read these files.
