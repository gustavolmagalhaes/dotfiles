# Default SSH key decrypted by agenix and target SSH user
ssh_key := "/run/agenix/homelabSshKey"
ssh_opts := "-i " + ssh_key + " -o IdentitiesOnly=yes"
servers := "ten king queen jack1"

# List available recipes
default:
    @just --list

# Deploy to a target host (builds on the target server and pulls from cache.nixos.org)
deploy host user="gus" ip=host:
    NIX_SSHOPTS="{{ssh_opts}}" \
    nixos-rebuild switch --flake .#{{host}} \
      --target-host {{user}}@{{ip}} \
      --build-host {{user}}@{{ip}} \
      --use-substitutes \
      --ask-sudo-password \
      --sudo

anywhere host ip:
    nix run --refresh github:nix-community/nixos-anywhere -- \
      --debug \
      --flake .#{{host}} \
      --ssh-option IdentityFile=/home/gus/homelab \
      --phases disko,install,reboot \
      --target-host root@{{ip}}

# Test a configuration on a host without adding it to the bootloader
test host user="gus":
    NIX_SSHOPTS="{{ssh_opts}}" \
    nixos-rebuild test --flake .#{{host}} \
      --target-host {{user}}@{{host}} \
      --build-host {{user}}@{{host}} \
      --use-substitutes \
      --sudo

# Build locally on your workstation and push to a trusted host.
# Hosts outside the LAN (e.g. four, in colocation) are reached over nebula: pass the nebula ip.
deploy-local-build host user="gus" ip=host:
    NIX_SSHOPTS="{{ssh_opts}}" \
    nixos-rebuild switch --flake .#{{host}} \
      --target-host {{user}}@{{ip}} \
      --use-substitutes \
      --ask-sudo-password \
      --sudo

# Deploy to four (Raspberry Pi 4, 2GB): build on this machine (aarch64 via binfmt), push over nebula
deploy-four user="gus": (deploy-local-build "four" user "10.67.67.4")

# Deploy sequentially to all configured LAN servers
deploy-all user="gus":
    @for host in {{servers}}; do \
        echo "==> Deploying $host..."; \
        just deploy $host {{user}}; \
    done

# Reboot all configured LAN servers
reboot-all user="gus":
    @for host in {{servers}}; do \
        echo "==> Rebooting $host..."; \
        ssh {{ssh_opts}} {{user}}@$host -t sudo reboot; \
    done

build-lxc host:
    nix build .#nixosConfigurations.{{host}}.config.system.build.tarball
    ## TODO: copy to remote host

build-iso host:
    nix build .#nixosConfigurations.{{host}}.config.system.build.isoImage

# Update flake.lock inputs
update:
    nix flake update
