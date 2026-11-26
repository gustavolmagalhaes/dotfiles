# Configuration for a wireguard client
{lib,config,pkgs,...}:let
  inherit (lib)
    mkOption
    types
    ;

  cfg = config.modules.networking.wireguard;

  # A single peer, mirroring the shape used by services.wireguard-server.
  peerType = types.submodule (
    { ... }:
    {
      options = {
        publicKey = mkOption {
          type = types.str;
          description = "The public key of the peer.";
        };
        endpoint = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "";
          description = "The endpoint of the peer, as `host:port`.";
        };
        allowedIPs = mkOption {
          type = types.listOf types.str;
          default = [ ];
          example = [ "10.10.0.0/24" ];
          description = "The IPs routed through this peer.";
        };
        persistentKeepalive = mkOption {
          type = types.nullOr types.int;
          default = null;
          example = 25;
          description = "Seconds between keepalive packets, useful behind NAT.";
        };
      };
    }
  );

  # A single wireguard interface.
  interfaceType = types.submodule (
    { ... }:
    {
      options = {
        ips = mkOption {
          type = types.listOf types.str;
          default = [ ];
          example = [ "10.10.0.2/24" ];
          description = "The IP addresses assigned to this interface.";
        };
        privateKeySecret = mkOption {
          type = types.path;
          description = ''
            Path to the age-encrypted wireguard private key for this interface.
            Generate with `nix run pkgs#wireguard-tools genkey > private.key`.
          '';
        };
        listenPort = mkOption {
          type = types.nullOr types.port;
          default = null;
          description = "The local UDP port to listen on. Defaults to a random port.";
        };
        dns = mkOption {
          type = types.listOf types.str;
          default = [ ];
          example = [ "10.10.0.1" ];
          description = "DNS servers to use while this interface is up. Requires systemd-resolved.";
        };
        peers = mkOption {
          type = types.listOf peerType;
          default = [ ];
          description = "Peers to connect to on this interface.";
        };
      };
    }
  );

  # Turn the declarative interface config into the nixpkgs wireguard shape,
  # pointing privateKeyFile at the decrypted age secret for each interface.
  mkInterface = name: iface: {
    inherit (iface) ips peers;
    privateKeyFile = config.age.secrets."wg-${name}".path;
  } // lib.optionalAttrs (iface.listenPort != null) {
    inherit (iface) listenPort;
  } // lib.optionalAttrs (iface.dns != [ ]) {
    postSetup = "${pkgs.systemd}/bin/resolvectl dns ${name} ${lib.concatStringsSep " " iface.dns}";
  };
in lib.my.mkModule { inherit config; } "networking.wireguard" "Wireguard client" {
  extraOptions = {
    interfaces = mkOption {
      type = types.attrsOf interfaceType;
      default = { };
      description = "Wireguard interfaces to bring up, keyed by interface name.";
    };
  };

  # One age secret per interface, holding its private key.
  age.secrets = lib.mapAttrs' (
    name: iface: lib.nameValuePair "wg-${name}" { file = iface.privateKeySecret; }
  ) cfg.interfaces;

  networking.wireguard.interfaces = lib.mapAttrs mkInterface cfg.interfaces;

  services.resolved.enable = true;
}
