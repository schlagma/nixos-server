# Configuration of the installed system. Copied to /mnt/etc/nixos by hand or
# deployed straight from this flake, see the README.

{ ... }:

{
  imports = [
    ./hardware.nix
    ./netcup.nix
    ./nextcloud.nix
    ./nginx.nix
    ./authelia.nix
    ./dokuwiki.nix
    ./collabora.nix
    ./crowdsec.nix
  ];

  sops.defaultSopsFile = ./secrets.yaml;

  # The vServer has to be set to UEFI boot in the netcup SCP
  # ("Medien" -> "Boot-Optionen").
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.tmp.useTmpfs = true;

  networking.hostName = "nixos-netcup";
  networking.nftables.enable = true;

  security.sudo.wheelNeedsPassword = false;

  users.users.schlagma = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [ "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDQD1kCdE0IWOt9Xg3J7PgkaDFQ1NWNRPM7dRy2R4sGm marc@schlagenhauf.net" ];
  };

  # Key only, so that nixos-rebuild --target-host works against this machine.
  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDQD1kCdE0IWOt9Xg3J7PgkaDFQ1NWNRPM7dRy2R4sGm marc@schlagenhauf.net"
  ];

  time.timeZone = "Europe/Berlin";

  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "de-latin1";
  };

  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = false;

  nix = {
    settings = {
      trusted-users = [ "@wheel" ];
      auto-optimise-store = true;
      experimental-features = [ "nix-command" "flakes" ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    extraOptions = ''
      min-free = 104857600
      max-free = 1073741824
    ''; # more readable: min-free = 100*1024*1024; max-free = 1024*1024*1024;
  };

  system.stateVersion = "26.05";
}
