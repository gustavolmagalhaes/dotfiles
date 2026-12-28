{ config, secrets, ... }: {

  age.secrets.githubKey.file = secrets.ten.githubAccessSshKey;
  age.secrets.triatloEnv.file = secrets.ten.triatloEnv;

  age.secrets.tunnelCredentials.file = secrets.ten.tunnelCredentials;


  modules = {
    services = {
      compose-deploy = {
        enable = true;
        url = "git@github.com:magivo-cmd/triatlo-club-management.git";
        branch = "main";
        interval = "20s";
        file = "compose.yaml";
        envFile = config.age.secrets.triatloEnv.path;
        sshKey = config.age.secrets.githubKey.path;
        postDeploy = ''echo SIM | DOCKER=podman bash atualizar-base-dados.sh'';
      };

      cloudflared = {
        enable = true;
        credentialsFile = config.age.secrets.tunnelCredentials.path;
        tunnels."dd343048-aee3-4d3e-954d-c0d2fc34cf28".ingress."triatlo-ten-homelab.magellanwolf.win" = "http://127.0.0.1:8080";
      };
    };
  };


}
