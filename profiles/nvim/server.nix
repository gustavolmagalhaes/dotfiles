# Light Neovim for servers: the shared base only. No LSP, completion,
# treesitter, telescope or formatters.
{ ... }:
{
  imports = [ ./base.nix ];

  programs.nixvim.waylandSupport = false; # no desktop, so no wl-clipboard
}
