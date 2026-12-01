{ self, config, pkgs, lib, nix-index-database, ... }:
let
  basePackages = config.environment.systemPackages;
in
{
  options = with lib; {
    containers = mkOption {
      type = types.attrsOf (types.submodule
        ({ ... }: {
          config = {
            autoStart = true;
            privateUsers = "pick";

            config = {
              system.stateVersion = "26.05";
              imports = [
                ./zsh.nix
                nix-index-database.nixosModules.nix-index
                {
                  nixpkgs.overlays = [ self.overlays.default ];
                }
              ];
              environment.systemPackages = basePackages;
            };
          };
        })
      );
    };
  };
  config = {
    virtualisation.containers.enable = true;
    virtualisation = {
      docker = {
        enable = true;
        daemon.settings = {
          firewall-backend = "nftables";
        };
      };
      # podman = {
      #   enable = true;

      #   # Create a `docker` alias for podman, to use it as a drop-in replacement
      #   dockerCompat = true;

      #   # Required for containers under podman-compose to be able to talk to each other.
      #   defaultNetwork.settings.dns_enabled = true;
      # };
    };
    virtualisation.oci-containers.backend = "docker";
    systemd.services.docker.path = [ pkgs.nftables ];


    # Useful otherdevelopment tools
    environment.systemPackages = with pkgs; [
      dive # look into docker image layers
      # podman-tui # status of containers in the terminal
      #docker-compose # start group of containers for dev
      #podman-compose # start group of containers for dev
    ];

    # network in docker breaks if it's not restarted when nftables restarts/reloads
    systemd.services.nftables.serviceConfig.ExecReloadPost = [
      "+/run/current-system/sw/bin/systemctl --no-block restart docker.service"
    ];
    systemd.services.docker.partOf = [ "nftables.service" ];
  };
}
