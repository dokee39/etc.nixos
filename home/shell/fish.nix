{ ... }:

{
  home.shell.enableFishIntegration = true;

  programs.fish = {
    enable = true;

    interactiveShellInit = ''
      status get-file prompts/nim.fish | source

      set -g fish_pager_color_selected_background --background=green
      set -g fish_pager_color_selected_completion brwhite
    '';

    functions = {
      nix = ''
        if test "$argv[1]" = shell; or test "$argv[1] $argv[2]" = "env shell"
          NIX_ENV_SHELL=1 command nix $argv
        else
          command nix $argv
        end
      '';

      fish_greeting = ''
        echo
        printf "Welcome to "
        set_color --bold blue
        printf "NixOS"
        set_color normal
        printf "!\n\n"
      '';

      fish_right_prompt = ''
        set -l printed 0

        if set -q DEVSHELL_NAME
          set_color --bold yellow
          printf "[dev#%s]" $DEVSHELL_NAME
          set_color normal
          set printed 1
        else if set -q IN_NIX_SHELL; or set -q NIX_ENV_SHELL
          set_color --bold blue
          printf "[nix shell]"
          set_color normal
          set printed 1
        end

        if set -q SSH_CONNECTION
          test $printed -eq 1; and printf " "
          set_color --bold green
          printf "[ssh]"
          set_color normal
        end
      '';
    };

    shellAbbrs = {
      mv = "mv -v";
      rm = "rm -v";
      cp = "cp -v";
    };
  };
}
