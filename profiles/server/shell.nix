{ profiles, ... }:
{
  imports = [ profiles.nvim.server ];

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = true;
      format = "$hostname$directory$git_branch$git_status$cmd_duration$line_break$character";

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };

      package.disabled = true;

      hostname = {
        ssh_only = true;
        trim_at = "";
        format = "[$hostname](bold blue) ";
        disabled = false;
      };

      cmd_duration = {
        min_time = 10000;
        format = " took [$duration](bold yellow)";
      };
    };
  };

  programs.zoxide = {
    enable = true;
    flags = [ "--cmd cd" ];
  };
}
