# Full Neovim: the shared base plus LSP, completion, treesitter, telescope,
# formatting and the Wayland clipboard.
{ ... }:
let
  # Shorthand for normal-mode keymaps that run Lua code
  luamap = key: lua: desc: {
    mode = "n";
    inherit key;
    action.__raw = lua; # `__raw` passes Lua code instead of a string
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
{
  imports = [ ./base.nix ];

  programs.nixvim = {
    # Share yank/paste with the system. wl-clipboard comes from
    # `waylandSupport`, which is on by default.
    clipboard.register = "unnamedplus";

    # ── Keymaps ──────────────────────────────────────────────────────────────
    # Telescope and LSP have their own keymap options further down.
    keymaps = [
      (luamap "<leader>d" "vim.diagnostic.open_float" "Show diagnostic")
      (luamap "<leader>cf"
        "function() require('conform').format({ async = true, lsp_format = 'fallback' }) end"
        "Format file"
      )
    ];

    # ── Diagnostics (errors and warnings in the text) ────────────────────────
    diagnostic.settings = {
      virtual_text = true;
      severity_sort = true;
      float.border = "rounded";
    };

    # ── Language servers ─────────────────────────────────────────────────────
    # Each server's package is installed for Neovim automatically.
    lsp = {
      servers = {
        nixd.enable = true;
        tinymist.enable = true; # Typst
        bashls.enable = true;
        basedpyright.enable = true; # Python
        # clangd.enable = true; # C and C++
        # rust_analyzer.enable = true;
      };

      keymaps = [
        (lspmap "gd" "definition" "Go to definition")
        (lspmap "gD" "declaration" "Go to declaration")
        (lspmap "<leader>cr" "rename" "Rename symbol")
        (lspmap "<leader>ca" "code_action" "Code action")
      ];

      # inlayHints.enable = true; # show inferred types inline
    };

    # ── Command-line tools the plugins call ──────────────────────────────────
    dependencies = {
      ripgrep.enable = true; # telescope live_grep
      fd.enable = true; # telescope find_files
    };

    # ── Plugins ──────────────────────────────────────────────────────────────
    plugins = {
      # Default server definitions (command, filetypes) used by `lsp.servers`
      lspconfig.enable = true;

      # Syntax trees. Installs every grammar by default.
      treesitter = {
        enable = true;
        highlight.enable = true;
        indent.enable = true;
      };

      # Completion menu: <C-space> open, <C-n>/<C-p> move, <C-y> accept
      blink-cmp = {
        enable = true;
        settings = {
          keymap.preset = "default"; # or "super-tab", "enter"
          completion.documentation.auto_show = true;
          signature.enabled = true;
        };
      };

      # Fuzzy finder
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
          format_on_save = { timeout_ms = 1000; lsp_format = "fallback"; };
        };
      };

      which-key.settings.spec = [
        {
          __unkeyed-1 = "<leader>f";
          group = "Find";
        }
        {
          __unkeyed-1 = "<leader>c";
          group = "Code";
        }
      ];

      gitsigns.enable = true; # changed lines in the gutter
    };

    # ── Escape hatches ───────────────────────────────────────────────────────
    # A plugin nixvim has no module for:
    # extraPlugins = [ pkgs.vimPlugins.vim-sleuth ]; # add `pkgs` to the arguments above
    #
    # Your own Lua, added to init.lua:
    # extraConfigLua = ''
    #   print("hello from nixvim")
    # '';
  };
}
