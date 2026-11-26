# Unprivileged NixOS LXC guest on Proxmox. Guest NixOS owns networking and hostname;
# Proxmox only provides the veth/bridge.
{ lib, modulesPath, ... }:
{
  imports = [ "${modulesPath}/virtualisation/proxmox-lxc.nix" ];

  proxmoxLXC = {
    privileged = false;
    manageNetwork = true;
    manageHostName = true;
  };

  networking.useDHCP = false;
  networking.useNetworkd = true;
  networking.networkmanager.enable = false;
  networking.useHostResolvConf = false;
  networking.nameservers = [ lib.my.homelab.king ]; # blocky

  systemd.network.networks."10-eth0" = {
    matchConfig.Name = "eth0";
    gateway = [ "192.168.68.1" ];
    networkConfig.IPv6AcceptRA = false;
  };

  # Root-only access: no extra login users.
#   users.users.root.openssh.authorizedKeys.keys = [ lib.my.sshKeys.homelab ];
#
#   services.openssh = {
#     enable = true;
#     ports = [ lib.my.ports.ssh ];
#     settings = {
#       PasswordAuthentication = false;
#       KbdInteractiveAuthentication = false;
#       PermitRootLogin = "prohibit-password";
#     };
#   };

  time.timeZone = "Europe/Lisbon";
  i18n.defaultLocale = "en_US.UTF-8";
}
