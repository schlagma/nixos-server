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

`nix develop` provides `colmena`, `sops`, `ssh-to-age` and the tools for `update-oci-images.sh`.

```
nix develop
colmena apply --on nixos-netcup
```

## Updates

- NixOS packages (including the Nextcloud apps): `nix flake update`
- OCI container images, pinned by digest in `oci-images/<name>.json`:
  `./update-oci-images.sh` inside `nix develop` moves every image to its
  newest version tag, `./update-oci-images.sh <name> [tag]` a single one,
  optionally to an exact tag. Review the diff, then deploy.

The pinning scheme and script are taken from
[ref-it/nixos-infra](https://github.com/ref-it/nixos-infra) (MIT).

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
