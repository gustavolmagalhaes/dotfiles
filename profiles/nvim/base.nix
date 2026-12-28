# Neovim (nixvim) settings shared by nvim.laptop and nvim.server.
# Import one of those two in a host, not this file.
{ lib, inputs, ... }:
let
  inherit (lib.my) colors;

  # Shorthand for normal-mode keymaps
  nmap = key: action: desc: {
    mode = "n";
    inherit key action;
    options = {
      inherit desc;
      silent = true;
    };
  };
in
{
  # The NixOS module, not the Home Manager one: servers have no Home Manager
  imports = [ inputs.nixvim.nixosModules.nixvim ];

  environment.shellAliases.vimdiff = "nvim -d";

  programs.nixvim = {
    enable = true;

    # ── Package and aliases ──────────────────────────────────────────────────
    viAlias = true; # `vi` runs nvim
    vimAlias = true; # `vim` runs nvim
    withRuby = false; # only needed by old Ruby plugins
    withPython3 = false; # only needed by old Python plugins

    # ── Editor settings: `:set` options (vim.opt) ────────────────────────────
    opts = {
      # Line numbers and gutter
      number = true;
      relativenumber = true;
      signcolumn = "yes"; # always there, so text does not jump
      cursorline = true;

      # Indentation
      expandtab = true; # Tab inserts spaces
      shiftwidth = 2; # width of one indent level
      tabstop = 2; # how wide a real tab looks
      softtabstop = 2; # how many spaces Tab/Backspace move
      smartindent = true;

      # Search
      ignorecase = true;
      smartcase = true; # case-sensitive once you type a capital

      # Display
      termguicolors = true;
      wrap = false;
      scrolloff = 8; # keep 8 lines visible around the cursor
      splitright = true;
      splitbelow = true;
      showmode = false; # lualine shows the mode already

      # Behaviour
      mouse = "a";
      undofile = true; # undo survives closing the file
      updatetime = 250; # ms of idle before CursorHold
      timeoutlen = 400; # ms to wait for the next key in a mapping
      confirm = true; # ask instead of failing on unsaved changes
    };

    # ── Global variables (vim.g) ─────────────────────────────────────────────
    globals = {
      mapleader = " "; # <leader> is Space
      maplocalleader = ",";
    };

    # ── Colours: onedark, repainted with lib/colors.nix ──────────────────────
    colorschemes.onedark = {
      enable = true;
      settings = {
        style = "dark";
        colors = {
          bg0 = colors.black; # editor background
          bg_d = colors.black; # sidebars and floats
          bg1 = colors.darkgrey; # cursor line
          bg2 = colors.grey;
          bg3 = colors.grey; # selection
          fg = colors.white;
          grey = colors.darkwhite; # comments
          light_grey = colors.lightwhite;
          red = colors.red;
          orange = colors.orange;
          yellow = colors.yellow;
          green = colors.green;
          cyan = colors.teal;
          blue = colors.lightblue;
          purple = colors.pink;
        };
      };
    };

    # ── Keymaps ──────────────────────────────────────────────────────────────
    keymaps = [
      (nmap "<Esc>" "<cmd>nohlsearch<CR>" "Clear search highlight")
      (nmap "<leader>w" "<cmd>write<CR>" "Save")
      (nmap "<leader>q" "<cmd>quit<CR>" "Quit")
      (nmap "<leader>e" "<cmd>Oil<CR>" "File explorer")

      (nmap "<C-h>" "<C-w>h" "Window left")
      (nmap "<C-j>" "<C-w>j" "Window down")
      (nmap "<C-k>" "<C-w>k" "Window up")
      (nmap "<C-l>" "<C-w>l" "Window right")

      # A mapping in several modes, written out in full
      {
        mode = [ "v" ];
        key = "<";
        action = "<gv";
        options.desc = "Unindent and keep selection";
      }
      {
        mode = [ "v" ];
        key = ">";
        action = ">gv";
        options.desc = "Indent and keep selection";
      }
    ];

    # ── Autocommands ─────────────────────────────────────────────────────────
    autoGroups.gus.clear = true;
    autoCmd = [
      {
        event = "TextYankPost";
        group = "gus";
        desc = "Flash yanked text";
        callback.__raw = "function() vim.hl.on_yank() end";
      }
    ];

    # ── Per-filetype settings ────────────────────────────────────────────────
    files."ftplugin/python.lua".localOpts = {
      shiftwidth = 4;
      tabstop = 4;
      softtabstop = 4;
    };

    # ── Plugins ──────────────────────────────────────────────────────────────
    plugins = {
      oil = {
        enable = true; # edit a directory like a text file
        settings.view_options.show_hidden = true;
      };
      which-key.enable = true; # popup listing the next possible keys
      lualine.enable = true; # status line
      nvim-autopairs.enable = true; # close brackets and quotes
      web-devicons.enable = true; # file icons (needs a Nerd Font in the terminal)
    };
  };
}
