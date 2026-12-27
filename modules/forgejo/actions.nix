{ config, ... }:
{
  sops.secrets."forgejo/runner-token" = { };
  services.forgejo-runner = {
    instances."quitte" = {
      enable = true;
      secrets.server.connections.default.token_url = config.sops.secrets."forgejo/runner-token".path;
      settings = {
        runner = {
          labels = [
            # provide a debian base with nodejs for actions
            "debian-latest:docker://library/node:lts"
            # fake the ubuntu name, because node provides no ubuntu builds
            "ubuntu-latest:docker://library/node:lts"
            # provide native execution on the host
            # "native:host"
          ];
        };
        server.connections.default = {
          url = "https://git.ifsr.de";
          # migrated from gitea-runner
          uuid = "a47be015-4ec2-43d7-87b3-0f4830992c95";
        };
        container = {
          # use podman's default network, otherwise dns was not working for some reason
          # network = "docker";
          # don't mount the docker socket into the build containers,
          # this would basically mean root on the host...
          docker_host = "-";
        };
      };
    };
  };
}
