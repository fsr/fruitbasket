{ ... }:
{
  services.rsyslogd = {
    enable = true;
    defaultConfig = ''
      $FileCreateMode 0640
      :programname, isequal, "postfix" /var/log/postfix.log

      auth.*                          -/var/log/auth.log
    '';
  };
  services.logrotate.settings = {
    header = {
      frequency = "weekly";
      missingok = true;
      notifempty = true;
      compress = true;
      delaycompress = true;
    };

    "/var/log/postfix.log" = {
      rotate = 156;

    };
  };
  # TODO port this script to settings
  # services.logrotate.configFile = pkgs.writeText "logrotate.conf" ''
  #   "/var/log/nginx/*.log" {
  #     postrotate
  #       [ ! -f /var/run/nginx/nginx.pid ] || kill -USR1 `cat /var/run/nginx/nginx.pid`
  #     endscript
  #     su nginx nginx
  #   }
  # '';
}
