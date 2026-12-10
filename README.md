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

`nix develop` provides `colmena`, `sops` and `ssh-to-age`.

```
nix develop
colmena apply --on nixos-netcup
```

## Secrets

Secrets are encrypted with [sops-nix](https://github.com/Mic92/sops-nix), one
file per host (`hosts/<host>/secrets.yaml`). The recipients are listed in
`.sops.yaml`: my own age key and the age key derived from the host's SSH key.
Edit with:

```
sops hosts/nixos-netcup/secrets.yaml
```

After reinstalling a host its SSH host key changes. Put the new key into
`.sops.yaml` (`ssh-keyscan -t ed25519 <ip> | ssh-to-age`) and re-encrypt with
`sops updatekeys hosts/<host>/secrets.yaml`.
