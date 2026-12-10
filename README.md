# NixOS server configuration

Configuration of my servers, one directory per host below `hosts/`.

| Host | Provider | Address |
| --- | --- | --- |
| `nixos-netcup` | netcup vServer | `152.53.86.229`, `2a0a:4cc0:c0:24b2::1` |

The host specific network values live at the top of the respective
`netcup.nix`; the disks are described by label in `hardware.nix`, so no
generated `hardware-configuration.nix` is needed.

## Installing a host

Boot the installer ISO from <https://github.com/schlagma/nixos-iso-marc>,
partition as described there and install straight from this flake:

```
nixos-install --flake github:schlagma/nixos-server#nixos-netcup --no-root-passwd
```

## Deploying changes

```
nixos-rebuild switch --flake .#nixos-netcup --target-host root@152.53.86.229
```
