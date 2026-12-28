{ lib, inputs, config, ... }:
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

  # Shorthand for keymaps that only exist while a language server is attached
  lspmap = key: lspBufAction: desc: {
    mode = "n";
    inherit key lspBufAction;
    options = { inherit desc; };
  };
in
lib.my.mkModule { inherit config; } "dev.nvim" "Neovim (nixvim)" {
  home-manager.sharedModules = [ inputs.nixvim.homeModules.nixvim ];

  hm.programs.nixvim = {
    enable = true;

    # ── Package and aliases ──────────────────────────────────────────────────
    viAlias = true; # `vi` runs nvim
    vimAlias = true; # `vim` runs nvim
    vimdiffAlias = true; # `vimdiff` runs `nvim -d`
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

      eol = false;
      fixeol = false;
    };

    globals = {
      mapleader = " "; # <leader> is Space
      maplocalleader = ",";
    };

    # Share yank/paste with the system. wl-clipboard comes from
    # `waylandSupport`, which is on by default.
    clipboard.register = "unnamedplus";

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

    keymaps = [
      (nmap "<Esc>" "<cmd>nohlsearch<CR>" "Clear search highlight")
      (nmap "<leader>w" "<cmd>write<CR>" "Save")
      (nmap "<leader>q" "<cmd>quit<CR>" "Quit")
      (nmap "<leader>e" "<cmd>Oil<CR>" "File explorer")

      (nmap "<C-h>" "<C-w>h" "Window left")
      (nmap "<C-j>" "<C-w>j" "Window down")
      (nmap "<C-k>" "<C-w>k" "Window up")
      (nmap "<C-l>" "<C-w>l" "Window right")

      (nmap "<leader>d" { __raw = "vim.diagnostic.open_float"; } "Show diagnostic")
      (nmap "<leader>cf" {
        __raw = "function() require('conform').format({ async = true, lsp_format = 'fallback' }) end";
      } "Format file")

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

    autoGroups.gus.clear = true;
    autoCmd = [
      {
        event = "TextYankPost";
        group = "gus";
        desc = "Flash yanked text";
        callback.__raw = "function() vim.hl.on_yank() end";
      }
    ];

    diagnostic.settings = {
      virtual_text = true;
      severity_sort = true;
      float.border = "rounded";
    };

    files."ftplugin/python.lua".localOpts = {
      shiftwidth = 4;
      tabstop = 4;
      softtabstop = 4;
    };

    lsp = {
      servers = {
        nixd.enable = true;
        tinymist.enable = true; # Typst
        bashls.enable = true;
        basedpyright.enable = true; # Python
        # clangd.enable = true; # C and C++
      };

      keymaps = [
        (lspmap "gd" "definition" "Go to definition")
        (lspmap "gD" "declaration" "Go to declaration")
        (lspmap "<leader>cr" "rename" "Rename symbol")
        (lspmap "<leader>ca" "code_action" "Code action")
      ];

    };

    dependencies = {
      ripgrep.enable = true; # telescope live_grep
      fd.enable = true; # telescope find_files
    };

    plugins = {
      lspconfig.enable = true;

      treesitter = {
        enable = true;
        highlight.enable = true;
        indent.enable = true;
      };

      blink-cmp = {
        enable = true;
        settings = {
          keymap.preset = "default"; # or "super-tab", "enter"
          completion.documentation.auto_show = true;
          signature.enabled = true;
        };
      };

      telescope = {
        enable = true;
        extensions.fzf-native.enable = true;
        keymaps = {
          "<leader>ff" = {
            action = "find_files";
            options.desc = "Find files";
          };
          "<leader>fg" = {
            action = "live_grep";
            options.desc = "Search text";
          };
          "<leader>fb" = {
            action = "buffers";
            options.desc = "Open buffers";
          };
          "<leader>fh" = {
            action = "help_tags";
            options.desc = "Help";
          };
        };
      };

      # Formatting, on demand with <leader>cf
      conform-nvim = {
        enable = true;
        autoInstall.enable = true; # installs the formatters named below
        settings = {
          formatters_by_ft = {
            nix = [ "nixfmt" ];
            sh = [ "shfmt" ];
            typst = [ "typstyle" ];
          };
          # Uncomment to format every time you save:
          # format_on_save = { timeout_ms = 1000; lsp_format = "fallback"; };
        };
      };

      oil = {
        enable = true; # edit a directory like a text file
        settings.view_options.show_hidden = true;
      };
      which-key = {
        enable = true; # popup listing the next possible keys
        settings.spec = [
          {
            __unkeyed-1 = "<leader>f";
            group = "Find";
          }
          {
            __unkeyed-1 = "<leader>c";
            group = "Code";
          }
        ];
      };
      lualine.enable = true; # status line
      gitsigns.enable = true; # changed lines in the gutter
      nvim-autopairs.enable = true; # close brackets and quotes
      web-devicons.enable = true; # file icons (needs a Nerd Font)
    };

    # ── Escape hatches ───────────────────────────────────────────────────────
    # A plugin nixvim has no module for:
    # extraPlugins = [ pkgs.vimPlugins.vim-sleuth ]; # add `pkgs` to the arguments above
    #
    # Your own Lua, added to init.lua:
    # extraConfigLua = ''
    #   print("hello from nixvim")
    # '';

    # nice touch from diogotcorreia
    extraConfigLua =
      ''
        if vim.env.SSH_TTY then
          vim.g.clipboard = 'osc52'
        end
      '';
  };
}
