{ ... }:

{
  services.nginx.virtualHosts."schlagenhauf.net" = {
    forceSSL = true;
    enableACME = true;
    root = "/var/www/schlagenhauf.net";
  };

  services.nginx.virtualHosts."www.schlagenhauf.net" = {
    forceSSL = true;
    enableACME = true;
    globalRedirect = "schlagenhauf.net";
  };

  systemd.tmpfiles.rules = [ "d /var/www/schlagenhauf.net 0755 schlagma users -" ];

  security.acme.acceptTerms = true;

  networking.firewall.allowedTCPPorts = [ 80 443 ];
}
