{ config, pkgs, ... }:

{
  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud35;

    hostName = "cloud.schlagenhauf.net";
    https = true;

    database.createLocally = true;
    config.dbtype = "pgsql";

    secretFile = config.sops.secrets.nextcloud-secrets.path;

    configureRedis = true;
    maxUploadSize = "16G";

    settings = {
      overwriteprotocol = "https";
      default_phone_region = "DE";
      maintenance_window_start = 1;
    };
    phpOptions."opcache.interned_strings_buffer" = "16";
  };

  sops.secrets.nextcloud-secrets = {
    sopsFile = ./secrets.yaml;
    owner = "nextcloud";
  };

  services.postgresql.package = pkgs.postgresql_18;

  services.nginx.virtualHosts."cloud.schlagenhauf.net" = {
    forceSSL = true;
    enableACME = true;
  };

  security.acme.acceptTerms = true;

  networking.firewall.allowedTCPPorts = [ 80 443 ];
}
