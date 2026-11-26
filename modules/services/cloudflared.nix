{lib,config,...}:let
  inherit (lib)
    mkOption
    types
    ;

  cfg = config.modules.services.cloudflared;
in lib.my.mkModule { inherit config; } "services.cloudflared" "Cloudflare Tunnel client" {
  extraOptions = {
    credentialsFile = mkOption {
      type = types.path;
      default = '''';
      description = ''
        Path to the tunnel credentials JSON file.

        Obtain it from the Cloudflare Zero Trust dashboard under
        Networks -> Tunnels -> <your tunnel> -> Configure -> Install connector,
        or via `cloudflared tunnel token <name>` / the credentials file created
        by `cloudflared tunnel create <name>`.
      '';
    };

    tunnels = mkOption {
      type = types.attrsOf (
        types.submodule (
          { ... }:
          {
            options = {
              ingress = mkOption {
                type = types.attrsOf types.str;
                default = { };
                example = {
                  "app.example.com" = "http://localhost:8080";
                };
                description = "Mapping of public hostname to local service.";
              };
              default = mkOption {
                type = types.str;
                default = "http_status:404";
                description = "Catch-all service when no ingress rule matches.";
              };
            };
          }
        )
      );
      default = { };
      description = "Cloudflare tunnels, keyed by tunnel UUID.";
    };
  };

  services.cloudflared = {
    enable = true;
    tunnels = lib.mapAttrs (_: tunnel: {
      credentialsFile = cfg.credentialsFile;
      inherit (tunnel) ingress default;
    }) cfg.tunnels;
  };
}
