{ config, lib, ... }:

let
  secret = name: config.sops.secrets."authelia/${name}".path;
  stateDir = "/var/lib/authelia-main";

  # Authelia refuses to start with OIDC but without clients, so the OIDC
  # provider is switched on together with the first client.
  oidcClients = [
    {
      client_id = "nextcloud";
      client_name = "Nextcloud";
      # Wird beim Start über den Template-Filter aus der sops-Datei gelesen
      client_secret = ''{{ secret "${secret "nextcloud-client-secret-digest"}" }}'';
      public = false;
      authorization_policy = "two_factor";
      consent_mode = "implicit";
      require_pkce = true;
      pkce_challenge_method = "S256";
      redirect_uris = [
        "https://cloud.schlagenhauf.net/apps/user_oidc/code"
        "https://cloud.schlagma.de/apps/user_oidc/code"
      ];
      scopes = [ "openid" "profile" "email" "groups" ];
      response_types = [ "code" ];
      grant_types = [ "authorization_code" ];
      access_token_signed_response_alg = "none";
      userinfo_signed_response_alg = "none";
      token_endpoint_auth_method = "client_secret_post";
    }
    {
      client_id = "dokuwiki";
      client_name = "Wiki";
      client_secret = ''{{ secret "${secret "dokuwiki-client-secret-digest"}" }}'';
      public = false;
      authorization_policy = "two_factor";
      consent_mode = "implicit";
      redirect_uris = [ "https://wiki.schlagenhauf.net/doku.php" ];
      scopes = [ "openid" "offline_access" "profile" "email" "groups" ];
      response_types = [ "code" ];
      grant_types = [ "authorization_code" "refresh_token" ];
      access_token_signed_response_alg = "none";
      userinfo_signed_response_alg = "none";
      token_endpoint_auth_method = "client_secret_post";
    }
  ];
  oidc = oidcClients != [ ];
in
{
  services.authelia.instances.main = {
    enable = true;

    secrets = {
      jwtSecretFile = secret "jwt-secret";
      storageEncryptionKeyFile = secret "storage-encryption-key";
    }
    // lib.optionalAttrs oidc {
      oidcHmacSecretFile = secret "oidc-hmac-secret";
      oidcIssuerPrivateKeyFile = secret "oidc-issuer-private-key";
    };

    # Für {{ secret "..." }} in den Client-Einstellungen
    environmentVariables.X_AUTHELIA_CONFIG_FILTERS = "template";

    settings = {
      theme = "auto";
      server.address = "tcp://127.0.0.1:9091/";
      log.level = "info";

      authentication_backend.file.path = secret "users";
      authentication_backend.password_reset.disable = true;

      access_control.default_policy = "two_factor";

      session.cookies = [
        {
          domain = "schlagenhauf.net";
          authelia_url = "https://auth.schlagenhauf.net";
        }
      ];

      storage.local.path = "${stateDir}/db.sqlite3";
      notifier.filesystem.filename = "${stateDir}/notification.txt";
    }
    // lib.optionalAttrs oidc {
      identity_providers.oidc.clients = oidcClients;
    };
  };

  sops.secrets = {
    "authelia/jwt-secret" = { };
    "authelia/storage-encryption-key" = { };
    "authelia/oidc-hmac-secret" = { };
    "authelia/oidc-issuer-private-key" = { };
    "authelia/users".owner = "authelia-main";
    "authelia/nextcloud-client-secret-digest".owner = "authelia-main";
    "authelia/dokuwiki-client-secret-digest".owner = "authelia-main";
  };

  services.nginx.virtualHosts."auth.schlagenhauf.net" = {
    forceSSL = true;
    enableACME = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:9091";
      recommendedProxySettings = true;
    };
  };
}
