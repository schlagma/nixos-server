{ config, ... }:

{
  services.crowdsec = {
    enable = true;
    autoUpdateService = true;

    hub.collections = [
      "crowdsecurity/linux"
      "crowdsecurity/sshd"
      "crowdsecurity/nginx"
      "crowdsecurity/http-cve"
      "crowdsecurity/nextcloud"
      "LePresidente/authelia"
    ];

    settings = {
      config.api.server.online_client.credentials_path = "${config.services.crowdsec.settings.config.config_paths.data_dir}/online_api_credentials.yaml";

      acquisitions = [
        {
          source = "journalctl";
          journalctl_filter = [ "_SYSTEMD_UNIT=sshd.service" ];
          labels.type = "syslog";
        }
        {
          source = "journalctl";
          journalctl_filter = [ "_SYSTEMD_UNIT=authelia-main.service" ];
          labels.type = "syslog";
        }
        {
          source = "journalctl";
          journalctl_filter = [ "SYSLOG_IDENTIFIER=Nextcloud" ];
          labels.type = "syslog";
        }
        {
          source = "file";
          filenames = [ "/var/log/nginx/*.log" ];
          labels.type = "nginx";
        }
      ];
    };

    extraGroups = [ "nginx" ];
    readOnlyPaths = [ "/var/log/nginx" ];
  };

  services.crowdsec-firewall-bouncer = {
    enable = true;
    registerBouncer.enable = true;
    settings.mode = "nftables";
  };
}
