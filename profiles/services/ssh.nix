# OpenSSH server configuration
{ lib, pkgs, ... }:
let
  sshKeys = [ lib.my.sshKeys.homelab ];
in
{
  environment.systemPackages = [pkgs.ghostty.terminfo];

  services.openssh = {
    enable = true;
    authorizedKeysFiles = lib.mkForce [ "/etc/ssh/authorized_keys.d/%u" ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
    ports = [ lib.my.ports.ssh ];

    # Disable RSA host key
    hostKeys = [
      {
        path = "/etc/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
  };
  usr.openssh.authorizedKeys.keys = sshKeys;
}
