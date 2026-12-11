{ config, ... }:

{
  services.nginx.virtualHosts."schlagenhauf.net" = {
    forceSSL = true;
    enableACME = true;
    root = "/var/www/schlagenhauf.net/www";
  };

  services.nginx.virtualHosts."www.schlagenhauf.net" = {
    forceSSL = true;
    enableACME = true;
    globalRedirect = "schlagenhauf.net";
  };

  services.nginx.virtualHosts."start.schlagma.de" = {
    forceSSL = true;
    enableACME = true;
    root = "/var/www/schlagma.de/start";
    extraConfig = ''
      add_header Content-Security-Policy "default-src 'none'; img-src 'self' https://cdn.schlagma.de; style-src 'self' https://cdn.schlagma.de; script-src 'self' https://cdn.schlagma.de; font-src 'self' https://cdn.schlagma.de; media-src 'self' https://cdn.schlagma.de; frame-ancestors 'none'; base-uri 'none';" always;
      add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload" always;
      add_header X-Content-Type-Options nosniff always;
      add_header X-Frame-Options SAMEORIGIN always;
      add_header Cache-Control public;
    '';
  };

  services.nginx.virtualHosts."cdn.schlagma.de" = {
    forceSSL = true;
    enableACME = true;
    root = "/var/www/schlagma.de/cdn";
    extraConfig = ''
      autoindex on;
      expires 1y;
      add_header Cache-Control public;
      add_header Access-Control-Allow-Origin "*" always;
      add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload" always;
      add_header X-Content-Type-Options nosniff always;
      add_header X-Frame-Options SAMEORIGIN always;
    '';
  };

  # HUGO-Seite, wird lokal gebaut und als fertige Dateien kopiert
  services.nginx.virtualHosts."abi.schlagma.de" = {
    forceSSL = true;
    enableACME = true;
    root = "/var/www/schlagma.de/abi/public";
    basicAuthFile = config.sops.secrets."nginx/abi-htpasswd".path;
    extraConfig = ''
      error_page 404 /404.html;
      add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload" always;
      add_header X-Content-Type-Options nosniff always;
      add_header X-Frame-Options SAMEORIGIN always;
    '';
  };

  sops.secrets."nginx/abi-htpasswd".owner = "nginx";

  systemd.tmpfiles.rules = [
    "d /var/www/schlagenhauf.net 0755 root root -"
    "d /var/www/schlagenhauf.net/www 0755 schlagma users -"
    "d /var/www/schlagma.de 0755 root root -"
    "d /var/www/schlagma.de/start 0755 schlagma users -"
    "d /var/www/schlagma.de/cdn 0755 schlagma users -"
    "d /var/www/schlagma.de/abi 0755 schlagma users -"
    "d /var/www/schlagma.de/abi/public 0755 schlagma users -"
  ];

  security.acme.acceptTerms = true;

  networking.firewall.allowedTCPPorts = [ 80 443 ];
}
