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

    # Alle Apps, die nicht mit Nextcloud ausgeliefert werden, kommen aus
    # nixpkgs und werden mit dem System aktualisiert. Der App Store ist aus.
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

    configureRedis = true;
    maxUploadSize = "16G";

    settings = {
      overwriteprotocol = "https";
      "overwrite.cli.url" = "https://cloud.schlagenhauf.net";
      trusted_domains = [ "cloud.schlagma.de" ];
      default_phone_region = "DE";
      maintenance_window_start = 1;
      serverid = 1;
      user_oidc = {
        use_pkce = true;
        # Authelia-Benutzer mit demselben Namen wie ein bestehender
        # Nextcloud-Benutzer melden sich als dieser an
        soft_auto_provision = true;
      };
    };
    phpOptions."opcache.interned_strings_buffer" = "16";
  };

  sops.secrets.nextcloud-secrets.owner = "nextcloud";
  sops.secrets."authelia/nextcloud-client-secret".owner = "nextcloud";

  # Anmeldung über Authelia (user_oidc), bei jedem Setup-Lauf eingetragen.
  # Die Anmeldung mit Nextcloud-Passwort bleibt daneben möglich.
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
