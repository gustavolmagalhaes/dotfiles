{ lib, secrets, config, pkgs, ... }:
let
  inherit (lib)
    mkIf
    mkEnableOption
    mkOption
    types
    optionals
    ;

  inherit (lib.my) nebula;

  moduleName = "networking.nebula";
  cfg = lib.getAttrFromPath (lib.splitString "." moduleName) config.modules;

  hostname = config.networking.hostName;
  servedRoutes = nebula.unsafeRoutes.${hostname} or [];
  isExitNode = servedRoutes != [];



  mapFirewallRules = cidrs: map (cidr:
      { port = "any"; proto = "any"; groups = [ nebula.adminGroup ] ; local_cidr = cidr; }
    ) cidrs;

  clientRoutes = lib.concatLists (lib.mapAttrsToList
    (exitHost: cidrs: map (route: { inherit route; via = nebula.hosts.${exitHost}; }) cidrs)
    (lib.filterAttrs (exitHost: _: exitHost != hostname) nebula.unsafeRoutes));

in lib.my.mkModule { inherit config; } moduleName "nebula ig" {
  hm.home.packages = [
    pkgs.nebula
  ];


  extraOptions = {
    isLighthouse = mkEnableOption "this node being a lighthouse (and relay)";

    interfaceName = mkOption {
      type = types.str;
      default = "nebula0";
    };

    firewall.inbound = mkOption {
      type = types.listOf types.attrs;
      default = [ ];
      description = "Extra nebula inbound rules (port/proto plus host or group).";
    };

    firewall.allowPinging = mkEnableOption "Allow pinging on this node.";
  };

  # Nebula Secret Setup
  age.secrets = {
    nebulaCA = {
      file = secrets.nebulaCA;
      owner = "nebula-mesh";
    };
    nebulaCert = {
      file = secrets.${config.networking.hostName}.nebulaCert;
      owner = "nebula-mesh";
    };
    nebulaKey = {
      file = secrets.${config.networking.hostName}.nebulaKey;
      owner = "nebula-mesh";
    };
    cloudflareDDNSToken = mkIf cfg.isLighthouse {
      file = secrets.cloudflareDDNSToken;
      owner = "nebula-mesh";
    };
  };

  services.nebula.networks.mesh = {
    enable = true;
    ca = config.age.secrets.nebulaCA.path;
    cert = config.age.secrets.nebulaCert.path;
    key = config.age.secrets.nebulaKey.path;

    isLighthouse = cfg.isLighthouse;
    isRelay = cfg.isLighthouse; # every lighthouse also relays
    # lighthouses don't list themselves or other lighthouses
    lighthouses = lib.optionals (!cfg.isLighthouse) (builtins.attrNames nebula.lighthouses);
    staticHostMap = nebula.lighthouses;

    listen = {
      host = "[::]"; # IPv4 and IPv6
      port = if cfg.isLighthouse then 4242 else 0; # 0 = random, fine behind NAT
    };
    tun.device = cfg.interfaceName;

    firewall.outbound = [
      {
        port = "any";
        proto = "any";
        host = "any";
      }
    ];
    firewall.inbound =
      (lib.lists.optional cfg.firewall.allowPinging {
        port = "any";
        proto = "icmp";
        host = "any";
      })
      ++ cfg.firewall.inbound
      ++ mapFirewallRules servedRoutes;

    settings = {
      punchy = {
        punch = true;
        respond = true;
      };
      # the map is required for machine to choose wlo1 interface and not nebula in local network
      # 1000 because wifi interfaces are normally 600, ethernet 100
      tun.unsafe_routes = map(r: r // {metric = 1000; })clientRoutes;
      # resolve both A and AAAA for the lighthouse DNS names
      static_map.network = "ip";
      lighthouse.local_allow_list.interfaces = {
        # don't advertise container bridge addresses
        "docker.*" = false;
        "br-[0-9a-f]{12}" = false;
      };
      relay = {
        relays = lib.optionals (!cfg.isLighthouse) (builtins.attrNames nebula.lighthouses);
        use_relays = !cfg.isLighthouse;
      };
    };
  };

  networking.firewall.interfaces.${cfg.interfaceName} = {
    allowedTCPPorts = map (r: r.port) (
      lib.filter (r: (r.proto or null) == "tcp" && builtins.isInt (r.port or null)) cfg.firewall.inbound
    );
    allowedUDPPorts = map (r: r.port) (
      lib.filter (r: (r.proto or null) == "udp" && builtins.isInt (r.port or null)) cfg.firewall.inbound
    );
  };

  networking.firewall.allowedUDPPorts = lib.optionals cfg.isLighthouse [ 4242 ];

  # uses cloudflare dns to reach mutable ipv4
  services.cloudflare-dyndns = mkIf cfg.isLighthouse {
    enable = true;
    apiTokenFile = config.age.secrets.cloudflareDDNSToken.path;
    domains = [ "world.${config.networking.hostName}.magellanwolf.win" ];
    proxied = false;
    ipv6 = true;
    frequency = "*:0/5";
  };

  # regarding exit nodes
  boot.kernel.sysctl."net.ipv4.ip_forward" = mkIf isExitNode (lib.mkForce 1);

  networking.firewall.extraForwardRules = mkIf isExitNode (
      lib.concatMapStrings (cidr: ''
        iifname "${cfg.nebulaInterface}" oifname "${config.my.networking.wiredInterface}" ip daddr ${cidr} accept
        iifname "${config.my.networking.wiredInterface}" oifname "${cfg.nebulaInterface}" ip saddr ${cidr} ct state established,related accept
      '') servedRoutes
    );

  networking.nftables.tables = lib.optionalAttrs isExitNode {
     nebula-exit-nat = {
       family = "ip";
       content = ''
         chain postrouting {
           type nat hook postrouting priority srcnat; policy accept;
           ${lib.concatMapStrings (cidr:
             "ip saddr ${lib.my.nebula.subnet} ip daddr ${cidr} counter masquerade\n"
           ) servedRoutes}
         }
       '';
     };
   };
}
