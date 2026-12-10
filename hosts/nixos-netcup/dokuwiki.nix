{ config, pkgs, ... }:

let
  root = "/var/www/wiki.schlagenhauf.net";
in
{
  users.users.dokuwiki = {
    isSystemUser = true;
    group = "dokuwiki";
  };
  users.groups.dokuwiki = { };
  users.users.nginx.extraGroups = [ "dokuwiki" ];

  systemd.tmpfiles.rules = [ "d ${root} 0750 dokuwiki dokuwiki -" ];

  services.phpfpm.pools.dokuwiki = {
    user = "dokuwiki";
    group = "dokuwiki";
    phpPackage = pkgs.php;
    settings = {
      "listen.owner" = config.services.nginx.user;
      "listen.group" = config.services.nginx.group;
      "pm" = "dynamic";
      "pm.max_children" = 8;
      "pm.start_servers" = 2;
      "pm.min_spare_servers" = 1;
      "pm.max_spare_servers" = 3;
    };
    phpOptions = ''
      upload_max_filesize = 32M
      post_max_size = 32M
    '';
  };

  services.nginx.virtualHosts."wiki.schlagenhauf.net" = {
    forceSSL = true;
    enableACME = true;
    inherit root;
    extraConfig = ''
      index doku.php;
      client_max_body_size 32M;
    '';
    locations = {
      "~ /(conf|bin|inc|vendor)/" = {
        priority = 100;
        extraConfig = "deny all;";
      };
      "~ /install\\.php$" = {
        priority = 100;
        extraConfig = "deny all;";
      };
      "~ ^/data/" = {
        priority = 100;
        extraConfig = "internal;";
      };
      "~ ^/lib.*\\.(js|css|gif|png|ico|jpg|jpeg|svg|woff2?)$".extraConfig = "expires 30d;";
      "/".tryFiles = "$uri $uri/ @dokuwiki";
      "@dokuwiki".extraConfig = ''
        rewrite ^/_media/(.*) /lib/exe/fetch.php?media=$1 last;
        rewrite ^/_detail/(.*) /lib/exe/detail.php?media=$1 last;
        rewrite ^/_export/([^/]+)/(.*) /doku.php?do=export_$1&id=$2 last;
        rewrite ^/(.*) /doku.php?id=$1&$args last;
      '';
      "~ \\.php$".extraConfig = ''
        try_files $uri =404;
        include ${config.services.nginx.package}/conf/fastcgi_params;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        fastcgi_param REDIRECT_STATUS 200;
        fastcgi_pass unix:${config.services.phpfpm.pools.dokuwiki.socket};
      '';
    };
  };
}
