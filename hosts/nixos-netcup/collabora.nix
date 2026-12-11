{ config, lib, pkgs, ... }:

let
  host = "office.schlagenhauf.net";
  port = 9980;
  # Nextcloud-Adressen, die Collabora benutzen dürfen (Punkte als Regex maskiert)
  nextclouds = [ "cloud\\.schlagenhauf\\.net" "cloud\\.schlagma\\.de" ];

  # Fest gepinnt in oci-images/collabora.json, aktualisieren mit
  # ./update-oci-images.sh collabora
  ociImages = import ../../oci-images { inherit lib pkgs; };
in
{
  virtualisation.podman.enable = true;
  virtualisation.oci-containers.backend = "podman";

  virtualisation.oci-containers.containers.collabora = {
    inherit (ociImages.collabora) image imageFile;
    ports = [ "127.0.0.1:${toString port}:9980" ];
    environment = {
      aliasgroup1 = lib.concatMapStringsSep "," (h: "https://${h}:443") nextclouds;
      server_name = host;
      dictionaries = "de_DE en_GB en_US";
      DONT_GEN_SSL_CERT = "1";
      # TLS macht nginx
      extra_params = "--o:ssl.enable=false --o:ssl.termination=true";
    };
    extraOptions = [
      # Collabora baut für jedes Dokument eine chroot-Umgebung
      "--cap-add=MKNOD"
      "--cap-add=SYS_CHROOT"
      # Der eingebaute Healthcheck fragt https ab, der Server spricht aber nur http
      ''--health-cmd=["/usr/bin/coolwsd","--probe","--o:ssl.enable=false"]''
    ];
  };

  services.nginx.virtualHosts.${host} = {
    forceSSL = true;
    enableACME = true;
    extraConfig = "client_max_body_size 100M;";
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      proxyWebsockets = true;
      extraConfig = "proxy_read_timeout 36000s;";
    };
  };

  # Nach jedem Setup-Lauf die Collabora-Adresse in Nextcloud Office eintragen
  systemd.services.nextcloud-setup.script = lib.mkAfter ''
    ${config.services.nextcloud.occ}/bin/nextcloud-occ config:app:set richdocuments wopi_url --value=https://${host}
    ${config.services.nextcloud.occ}/bin/nextcloud-occ config:app:set richdocuments wopi_allowlist --value=10.88.0.0/16
  '';
}
