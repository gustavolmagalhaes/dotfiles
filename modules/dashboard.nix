# Dashboard metadata, declared next to each service and collected by Glance
{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  options.my.dashboard = mkOption {
    default = { };
    description = "Services this host shows on the homelab dashboard.";
    type = types.attrsOf (
      types.submodule (
        { name, ... }:
        {
          options = {
            title = mkOption {
              type = types.str;
              default = name;
            };
            port = mkOption {
              type = types.port;
              description = "Port the service listens on, reachable from queen.";
            };
            url = mkOption {
              type = types.str;
              default = "http://${name}.lan";
              description = "Link opened from the dashboard.";
            };
            category = mkOption {
              type = types.str;
              default = "Services";
            };
            icon = mkOption {
              type = types.nullOr types.str;
              default = null;
              example = "di:jellyfin";
            };
          };
        }
      )
    );
  };
}
