# Backup target. Clients use modules.services.restic.
{ ... }: {
  modules.services.restic-server = {
    enable = true;
    dataDir = "/var/lib/restic";
    # Keyed by hostname (must match the client's nebula certificate name), e.g.
    # ten.publicKey = "ssh-ed25519 AAAA... restic@ten";
    clients = { };
  };
}
