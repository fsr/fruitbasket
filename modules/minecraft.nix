{ lib, ... }:
let
#  tudV4 = "141.30.0.0/16, 141.76.0.0/16";
#  tudV6 = "2a13:dd80::/29"; #, 2001:638:90b::/48";
#  mcTcp = "25565, 19132"; # Java and Bedrock
#  mcUdp = "19132, 19133"; # Bedrock
#  mcBlueMap = "8100";
  tudNets = [ "141.30.0.0/16" "141.76.0.0/16" "2a13:dd80::/29" ]; # "2001:638:90b::/48"
in
{
  systemd.nspawn.minecraft = {
    enable = true;
    networkConfig = {
      Private = false;
      VirtualEthernet = false;
    };
  };

  systemd.targets.machines.wants = [ "systemd-nspawn@minecraft.service" ];

  networking.firewall = {
    allowedTCPPorts = [ 25565 19132 ];
    allowedUDPPorts = [ 19132 19133 ];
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
      extraConfig = ''
        ${lib.concatMapStrings (net: "allow ${net};\n") tudNets}
        deny all;

        # BlueMap pushes live player markers; buffering would delay/break that
        proxy_buffering off;
        proxy_read_timeout 1h;
      '';
    };
  };
	

}
