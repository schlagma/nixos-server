{ config, lib, pkgs, ... }:

{
  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud35;

    hostName = "cloud.schlagenhauf.net";
    https = true;

    database.createLocally = true;
    config.dbtype = "pgsql";

    secretFile = config.sops.secrets.nextcloud-secrets.path;

    extraApps = {
      inherit (config.services.nextcloud.package.packages.apps)
        calendar
        contacts
        forms
        notes
        richdocuments
        user_oidc
        ;
    };
    appstoreEnable = false;

    notify_push.enable = true;

    configureRedis = true;
    maxUploadSize = "16G";

    settings = {
      overwriteprotocol = "https";
      "overwrite.cli.url" = "https://cloud.schlagenhauf.net";
      trusted_domains = [ "cloud.schlagma.de" ];
      default_phone_region = "DE";
      maintenance_window_start = 1;
      serverid = 1;
      trusted_proxies = [ "127.0.0.1" "::1" "152.53.86.229" "2a0a:4cc0:c0:24b2::229" ];
      user_oidc = {
        use_pkce = true;
        soft_auto_provision = true;
      };
    };
    phpOptions = {
      "opcache.max_accelerated_files" = "32531";
      "opcache.memory_consumption" = "256";
      "opcache.interned_strings_buffer" = "32";
      "opcache.revalidate_freq" = "60";
    };
    poolSettings = {
      "pm" = "dynamic";
      "pm.max_children" = "40";
      "pm.start_servers" = "8";
      "pm.min_spare_servers" = "4";
      "pm.max_spare_servers" = "12";
      "pm.max_requests" = "500";
      "pm.status_path" = "/status";
    };
  };

  sops.secrets.nextcloud-secrets.owner = "nextcloud";
  sops.secrets."authelia/nextcloud-client-secret".owner = "nextcloud";

  systemd.services.nextcloud-setup.script = lib.mkAfter ''
    ${config.services.nextcloud.occ}/bin/nextcloud-occ user_oidc:provider Authelia \
      --clientid=nextcloud \
      --clientsecret="$(cat ${config.sops.secrets."authelia/nextcloud-client-secret".path})" \
      --discoveryuri=https://auth.schlagenhauf.net/.well-known/openid-configuration \
      --scope="openid email profile groups" \
      --unique-uid=0 \
      --mapping-uid=preferred_username \
      --mapping-display-name=name \
      --mapping-email=email
  '';

  services.postgresql.package = pkgs.postgresql_18;
  services.postgresql.settings.shared_buffers = "1GB";

  services.nginx.virtualHosts."cloud.schlagenhauf.net" = {
    serverAliases = [ "cloud.schlagma.de" ];
    forceSSL = true;
    enableACME = true;
  };
}
