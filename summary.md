# NixOS LXC Containers --- Conversation Summary

## Goals

-   Build lightweight NixOS containers for Proxmox LXC.
-   Keep the configuration declarative and managed through the existing
    Nix flake.
-   Use minimal system services and avoid workstation-specific
    configuration.
-   Root-only login for the container (no additional interactive user
    required).
-   No Home Manager in containers or server VMs; Home Manager should
    remain workstation-only.

## Host discovery and layout

-   The flake already discovers hosts via `mkHosts ./hosts`.
-   Based on the generator discussion, host discovery appears to expect
    immediate host directories under `hosts/`; avoid nested layouts such
    as `hosts/lxc/dns/` unless the generator is updated.
-   Example host layout discussed: `hosts/pve-dns/`.
-   The current generator and repository files were not reliably fetched
    during this conversation, so layout assumptions and code suggestions
    still need verification against the actual files.

## LXC configuration direction

-   Use a shared minimal LXC role/module imported by container hosts.
-   Intended Proxmox/NixOS integration was discussed using the NixOS
    `virtualisation/proxmox-lxc.nix` module, but its exact options
    should be checked against the flake's pinned Nixpkgs.
-   Target a container configuration that:
    -   uses `boot.isContainer = true`
    -   enables `systemd-networkd` as appropriate and disables
        NetworkManager
    -   manages guest networking declaratively inside NixOS
    -   keeps the Proxmox host responsible for the bridge and virtual
        NIC
    -   uses unprivileged containers (`privileged = false`)
    -   minimizes enabled services/packages
-   The desired guest network ownership: Proxmox supplies the virtual
    interface/host bridge, while guest NixOS config manages the guest
    IP/network settings (subject to validating the Proxmox LXC module
    options).
-   A tarball build command was mentioned as a possible output, but no
    build was executed or verified:
    `nix build .#nixosConfigurations.pve-dns.config.system.build.tarball`

## Root-only user setup

-   Container should not need a separate normal user account.
-   Root access is intended for interactive administration; avoid
    creating extra login users by default.
-   The ordinary `gus` user and Home Manager setup remain relevant for
    workstation hosts, not the containers.

## Home Manager: keep it out of LXC/server VMs

-   Home Manager has little/no resident runtime overhead by itself; it
    is primarily configuration and activation/profile machinery.
-   The meaningful overhead for minimal systems can come from HM-managed
    packages/dependencies, user profile generations, activation
    configuration, disk closure size, and rebuild/evaluation complexity.
-   `programs.home-manager.enable` is **not** the same as
    importing/enabling the Home Manager NixOS module. Setting it false
    disables the HM CLI integration, but doesn't remove other HM
    configuration.
-   For containers and server VMs, desired result is **no Home Manager
    module import and no HM user profile/config generation**.
-   Preferred architecture: Home Manager is opt-in, imported only by
    workstation hosts. LXC/server VM hosts should not import it.
-   Avoid adding a per-container `hm.enable = false` flag everywhere.
    Prefer an opt-in import pattern so newly created LXC hosts don't get
    HM by default.
-   The shared `modules/home.nix` can continue creating a regular NixOS
    user (`gus`) independently, if needed, but its bridge into
    `home-manager.users.*` should be gated by the Home Manager module
    being present. An option-tree check like `options ? home-manager`
    was discussed as a possible guard, but it was not verified in the
    repository and should be checked against actual module structure.
-   For root-only LXCs, no `gus` account is needed at all unless
    explicitly desired.

## Workstation vs. LXC/server target

  Host type        Home Manager
  ---------------- ------------------
  Desktop/laptop   Enabled/imported
  Proxmox LXC      Absent
  Server VM        Absent
  Utility VM       Absent

## Verification still needed

-   Fetch/review the real repository files: `flake.nix`,
    `lib/generators.nix`, `modules/home.nix`, and a sample host
    configuration.
-   Confirm generator behavior (flat host directory discovery, module
    auto-import behavior).
-   Confirm exact Proxmox LXC NixOS module options against pinned
    Nixpkgs.
-   Validate networking ownership and options with the intended Proxmox
    LXC setup.
-   Build the container configuration and verify the generated tarball.
-   Check that LXC/server hosts do not import Home Manager and that no
    HM user profiles/generations are present.
-   Inspect the final closure and enabled services to confirm
    minimality.

## Caution

Earlier file-access attempts did not reliably retrieve the repository;
code examples were architectural proposals, not verified patches. No
container build or deployment was performed.
