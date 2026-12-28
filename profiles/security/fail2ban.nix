{lib,...}: {
  services.fail2ban = {
      enable = true;
      ignoreIP = [
        "${lib.my.nebula.subnet}" # Nebula network
      ];
    };
}
