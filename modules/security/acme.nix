{ lib, config, secrets, ... }:
let
  inherit (lib.my)
    email;
  cfg = config.modules.security.acme;
in lib.my.mkModule { inherit config; } "security.acme" "" {

  age.secrets.cloudflare-token = {
    file = secrets.cloudflareDDNSToken;
    owner = "acme";
    group = "acme";
    mode = "0400";
  };

  extraOptions = {
    hostDomain = lib.mkOption {
      type = lib.types.str;
      description = "base domain for the host";
    };
  };

  security.acme = {
    acceptTerms = true;
    defaults.email = email;

    certs.${cfg.hostDomain} = {
      domain = "*.${cfg.hostDomain}";
      extraDomainNames = [ cfg.hostDomain ];
      dnsProvider = "cloudflare";
      # Ask a public resolver, so local DNS overrides don't break validation
      dnsResolver = "1.1.1.1:53";
      credentialFiles.CF_DNS_API_TOKEN_FILE = config.age.secrets.cloudflare-token.path;
      group = config.services.nginx.group;
    };
  };
}
