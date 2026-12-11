{ config, lib, pkgs, ... }:

let
  # Jede Instanz bekommt eigenen Benutzer und eigenen PHP-FPM-Pool
  # (dokuwiki-<name>), damit die Wikis gegenseitig nicht an ihre Dateien kommen.
  wikis = {
    wiki = {
      host = "wiki.schlagenhauf.net";
      root = "/var/www/schlagenhauf.net/wiki";
    };
    freizeit = {
      host = "freizeit.schlagma.de";
      root = "/var/www/schlagma.de/freizeit";
    };
  };

  mkWiki = name: { host, root }:
    let
      user = "dokuwiki-${name}";
    in
    {
      users.users.${user} = {
        isSystemUser = true;
        group = user;
      };
      users.groups.${user} = { };
      users.users.nginx.extraGroups = [ user ];

      systemd.tmpfiles.rules = [ "d ${root} 0750 ${user} ${user} -" ];

      services.phpfpm.pools.${user} = {
        inherit user;
        group = user;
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
        phpOptions = {
          expose_php = "Off";
          upload_max_filesize = "32M";
          post_max_size = "32M";
        };
      };

      services.nginx.virtualHosts.${host} = {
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
            fastcgi_pass unix:${config.services.phpfpm.pools.${user}.socket};
          '';
        };
      };
    };
in
# /var/www/schlagma.de selbst legt nginx.nix an
lib.mkMerge (
  lib.mapAttrsToList mkWiki wikis
  ++ [
    {
      # Alte Adresse, behält Pfad und Parameter
      services.nginx.virtualHosts."wiki.schlagma.de" = {
        forceSSL = true;
        enableACME = true;
        globalRedirect = "wiki.schlagenhauf.net";
      };
    }
  ]
)
