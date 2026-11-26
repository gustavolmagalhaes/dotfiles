# Host configuration for pve-proxy (LXC nginx reverse proxy for *.lan)
{ lib, profiles, ... }:
{
  imports = with profiles; [
    services.ssh
    server.shell
    server.lxc
  ];

  # Per-host address; the gateway and DNS come from the lxc profile.
  systemd.network.networks."10-eth0".address = [
    "${lib.my.homelab.queen}/24" # TODO: confirm this address is free
  ];

  system.stateVersion = "26.05";
}
