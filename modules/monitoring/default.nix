{ lib, config, ... }:
let
  domain = "monitoring.${config.networking.domain}";
in
{
  sops.secrets."grafana/oidc_secret" = {
    owner = "grafana";
  };
  sops.secrets."grafana/secret_key" = {
    owner = "grafana";
  };
  # grafana configuration
  services.grafana = {
    enable = true;
    settings = {
      server = {
        inherit domain;
        http_addr = "127.0.0.1";
        http_port = 2342;
        root_url = "https://monitoring.ifsr.de";
      };
      security.secret_key = "$__file{${config.sops.secrets."grafana/secret_key".path}}";
      database = {
        type = "postgres";
        user = "grafana";
        host = "/run/postgresql";
      };
      auth.disable_login_form = true;
      "auth.generic_oauth" = {
        enabled = true;
        name = "iFSR";
        allow_sign_up = true;
        client_id = "grafana";
        client_secret = "$__file{${config.sops.secrets."grafana/oidc_secret".path}}";
        scopes = "openid email profile offline_access roles";

        email_attribute_path = "email";
        login_attribute_path = "username";
        name_attribute_path = "full_name";

        auth_url = "https://idm.ifsr.de/application/o/authorize/";
        token_url = "https://idm.ifsr.de/application/o/token/";
        api_url = "https://idm.ifsr.de/application/o/userinfo/";
        role_attribute_path = "contains(groups, 'admins') && 'GrafanaAdmin' || contains(groups, 'grafana') && 'Editor' || 'Viewer'";
        allow_assign_grafana_admin = true;
      };
    };
  };

  services.postgresql = {
    ensureUsers = [
      {
        name = "grafana";
        ensureDBOwnership = true;
      }
      {
        name = "postgres-exporter";
      }
    ];
    ensureDatabases = [ "grafana" ];
  };

  services.prometheus = {
    enable = true;
    port = 9090;
    exporters = {
      node = {
        enable = true;
        enabledCollectors = [ "systemd" ];
        port = 9002;
      };
      smartctl = {
        enable = true;
        group = "disk";
      };
      postgres = {
        enable = true;
        dataSourceName = "user=postgres-exporter database=postgres host=/run/postgresql sslmode=disable";
      };
    };
    scrapeConfigs = [
      {
        job_name = "node";
        static_configs = [{
          targets = [ "quitte:${toString config.services.prometheus.exporters.node.port}" ];
        }];
        scrape_interval = "15s";
      }
      {
        job_name = "smartctl";
        static_configs = [{
          targets = [ "quitte:${toString config.services.prometheus.exporters.smartctl.port}" ];
        }];
        scrape_interval = "15s";
      }
      {
        job_name = "rspamd";
        static_configs = [{
          targets = [ "quitte:11334" ];
        }];
        scrape_interval = "15s";
      }
      {
        job_name = "postgres";
        static_configs = [{
          targets = [ "quitte:${toString config.services.prometheus.exporters.postgres.port}" ];
        }];
        scrape_interval = "15s";
      }
    ];
  };
  systemd.services.prometheus-node-exporter.serviceConfig = {
    # we have to see the real homes. Otherwise the exporter reports garbage for the ZFS dataset we mount on /home
    ProtectHome = lib.mkForce false;
  };

  # nginx reverse proxy
  services.nginx.virtualHosts.${domain} = {
    extraConfig = ''
      allow 141.30.0.0/16;
      allow 141.76.0.0/16;
      deny all;
    '';
    locations."/" = {
      proxyPass = "http://localhost:${toString config.services.grafana.settings.server.http_port}";
      proxyWebsockets = true;
    };
  };
}
