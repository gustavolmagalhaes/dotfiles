# Public HTTPS reverse proxy: each site maps a domain to an upstream.
# TLS uses the wildcard certificate from modules.security.acme.
{ lib, config, ... }:
let
  inherit (lib) mkOption types concatMapStrings optionalString;

  cfg = config.modules.networking.proxy;
  acme = config.modules.security.acme;

  # Outbound ranges: https://platform.claude.com/docs/en/api/ip-addresses
  anthropicIPs = [ "160.79.104.0/21" "153.61.208.0/20" ];

  # A wildcard covers the base domain and exactly one label below it
  coveredByCert = domain:
    domain == acme.hostDomain
    || (lib.hasSuffix ".${acme.hostDomain}" domain
      && !lib.hasInfix "." (lib.removeSuffix ".${acme.hostDomain}" domain));

  mkLocation = site:
    let
      https = lib.hasPrefix "https://" site.upstream;
    in
    {
      proxyPass = site.upstream;
      proxyWebsockets = true;
      # Headers are set below, because Host depends on the upstream
      recommendedProxySettings = false;
      extraConfig = concatMapStrings (ip: "allow ${ip};\n") site.allowedIPs
        + optionalString (site.allowedIPs != [ ]) "deny all;\n"
        + ''
          proxy_set_header Host ${if https then "$proxy_host" else "$host"};
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-Host $host;

          # Keep streamed responses (MCP) flowing
          proxy_buffering off;
          proxy_read_timeout 1h;
        ''
        + optionalString https ''
          proxy_ssl_server_name on;
          proxy_ssl_verify on;
          proxy_ssl_verify_depth 3;
          proxy_ssl_trusted_certificate /etc/ssl/certs/ca-certificates.crt;
        '';
    };

  mkVirtualHost = site: lib.nameValuePair site.domain {
    onlySSL = true;
    useACMEHost = acme.hostDomain;
    locations =
      if site.paths == [ ] then
        { "/" = mkLocation site; }
      else
        lib.listToAttrs (map (p: lib.nameValuePair "= ${p}" (mkLocation site)) site.paths)
        // { "/".return = "404"; };
  };
in
lib.my.mkModule { inherit config; } "networking.proxy" "Public reverse proxy" {
  extraOptions = {
    sites = mkOption {
      default = [ ];
      description = "Domains to publish and where each one goes.";
      type = types.listOf (types.submodule {
        options = {
          domain = mkOption {
            type = types.str;
            description = "Public domain, covered by the host's wildcard certificate.";
          };
          upstream = mkOption {
            type = types.str;
            example = "http://10.67.67.10:8080";
            description = "Backend URL, without a path.";
          };
          paths = mkOption {
            type = types.listOf types.str;
            default = [ ];
            example = [ "/mcp" ];
            description = "Exact paths to expose. Empty exposes everything.";
          };
          allowedIPs = mkOption {
            type = types.listOf types.str;
            default = anthropicIPs;
            description = "IP ranges allowed in. An empty list allows anyone.";
          };
        };
      });
    };
  };

  assertions = [
    {
      assertion = lib.all (s: coveredByCert s.domain) cfg.sites;
      message = "public-proxy: each domain must be ${acme.hostDomain} or one label below it.";
    }
    {
      assertion = lib.allUnique (map (s: s.domain) cfg.sites);
      message = "public-proxy: each domain can only be listed once.";
    }
  ];

  modules.security.acme.enable = true;

  services.nginx = {
    enable = true;
    recommendedTlsSettings = true;
    recommendedOptimisation = true;

    virtualHosts = lib.listToAttrs (map mkVirtualHost cfg.sites) // {
      # Reject requests for unknown names
      "_" = {
        default = true;
        rejectSSL = true;
      };
    };
  };

  # Certificates use DNS validation, so port 80 stays closed
  networking.firewall.allowedTCPPorts = [ 443 ];
}
