{ config, lib, ... }:

let
  secret = name: config.sops.secrets."authelia/${name}".path;
  stateDir = "/var/lib/authelia-main";

  # Authelia refuses to start with OIDC but without clients, so the OIDC
  # provider is switched on together with the first client.
  oidcClients = [ ];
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
