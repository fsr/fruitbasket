{ config, ... }:
# let
#  tudV4 = "141.30.0.0/16, 141.76.0.0/16";
#  tudV6 = "2a13:dd80::/29"; #, 2001:638:90b::/48";
#  mcTcp = "25565, 19132"; # Java and Bedrock
#  mcUdp = "19132, 19133"; # Bedrock
#  mcBlueMap = "8100";
# tudNets = [ "141.30.0.0/16" "141.76.0.0/16" "2a13:dd80::/29" ]; # "2001:638:90b::/48"
# in
{
  sops.secrets."bluemap_htaccess".owner = "nginx";
  fileSystems."/var/lib/machines/minecraft" = {
    device = "rpool/nixos/var/lib/machines/minecraft";
    fsType = "zfs";
  };
  systemd.nspawn.minecraft = {
    enable = true;
    settings.Network = {
      Private = false;
      VirtualEthernet = false;
    };
  };

  # should even work without this line ~rouven
  systemd.targets.machines.wants = [ "systemd-nspawn@minecraft.service" ];

  # prevent overloading the whole system
  systemd.services."systemd-nspawn@minecraft" = {
    overrideStrategy = "asDropin";
    serviceConfig = {
      MemoryHigh = "48G";
      MemoryMax = "56G";
    };
  };

  networking.firewall = {
    allowedTCPPorts = [ 25565 19132 ];
    allowedUDPPorts = [ 19132 19133 24454 ];
  };

  #  networking.firewall.extraInputRules = ''
  #    ip  saddr { ${tudV4} } tcp dport { ${mcTcp} } counter accept comment "Minecraft TCP from TUD nets"
  #    ip  saddr { ${tudV4} } udp dport { ${mcUdp} } counter accept comment "Minecraft UDP from TUD nets"
  #    ip6 saddr { ${tudV6} } tcp dport { ${mcTcp} } counter accept comment "Minecraft TCP from TUD nets (v6)"
  #    ip6 saddr { ${tudV6} } udp dport { ${mcUdp} } counter accept comment "Minecraft UDP from TUD nets (v6)"

  #     ip  saddr { ${tudV4} } tcp dport { ${mcBlueMap} } counter accept comment "Minecraft BlueMap TCP from TUD nets"
  #     ip6 saddr { ${tudV6} } tcp dport { ${mcBlueMap} } counter accept comment "Minecraft BlueMap TCP from TUD nets (v6)"
  #  '';

  # BlueMap: https://map.mc.ifsr.de -> 127.0.0.1:8100, TUD only
  services.nginx.virtualHosts."map.mc.ifsr.de" = {
    locations."/" = {
      proxyPass = "http://127.0.0.1:8100";
      basicAuthFile = config.sops.secrets."bluemap_htaccess".path;
      extraConfig = ''
        # BlueMap pushes live player markers; buffering would delay/break that
        proxy_buffering off;
        proxy_read_timeout 1h;
      '';
    };
  };

  services.prometheus.scrapeConfigs = [{
    job_name = "minecraft";
    static_configs = [{ targets = [ "127.0.0.1:9101" ]; }];
    scrape_interval = "15s";
  }];
}
