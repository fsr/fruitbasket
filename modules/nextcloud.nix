{ config, pkgs, ... }:
let
  domain = "nc.${config.networking.domain}";
in
{
  services = {
    nextcloud = {
      enable = true;
      configureRedis = true;
      package = pkgs.nextcloud35;
      hostName = domain;
      https = true; # Use https for all urls
      config = {
        dbtype = "pgsql";
      };
      # postgres database is configured automatically
      database.createLocally = true;

      # enable HEIC image preview
      settings.enabledPreviewProviders = [
        "OC\\Preview\\BMP"
        "OC\\Preview\\GIF"
        "OC\\Preview\\JPEG"
        "OC\\Preview\\Krita"
        "OC\\Preview\\MarkDown"
        "OC\\Preview\\MP3"
        "OC\\Preview\\OpenDocument"
        "OC\\Preview\\PNG"
        "OC\\Preview\\TXT"
        "OC\\Preview\\XBitmap"
        "OC\\Preview\\HEIC"
      ];

    };
  };

  # ensure that postgres is running *before* running the setup
  systemd.services."nextcloud-setup" = {
    requires = [ "postgresql.service" ];
    after = [ "postgresql.service" ];
  };
  services.nginx.virtualHosts."${domain}".extraConfig = ''
    allow 141.30.0.0/16;
    allow 141.76.0.0/16;
    deny all;
  '';
}
