# misguided.shell — the interactive shell: zsh (oh-my-zsh), starship, eza, bat,
# fzf (fd + bat preview), zoxide, tmux, fastfetch, pay-respects and direnv.
#
# `misguided.shell` includes every tool. To drop one on a host, exclude it in
# that host's aspect:   excludes = [ misguided.shell.tmux ];
# or include only the ones you want:   includes = [ misguided.shell.zsh misguided.shell.eza ];
# (zsh itself is the login shell via den.batteries.user-shell in mercury.nix.)
{ lib, misguided, ... }:
{
  misguided.shell = {
    includes = [
      misguided.shell.zsh
      misguided.shell.starship
      misguided.shell.eza
      misguided.shell.bat
      misguided.shell.fzf
      misguided.shell.zoxide
      misguided.shell.tmux
      misguided.shell.pay-respects
      misguided.shell.direnv
      misguided.shell.fastfetch
    ];

    zsh.homeManager =
      { config, pkgs, ... }:
      {
        programs.zsh = {
          enable = true;
          enableCompletion = true;
          autosuggestion.enable = true;
          syntaxHighlighting.enable = true;
          history = {
            size = 10000;
            path = "${config.xdg.dataHome}/zsh/history";
          };
          oh-my-zsh = {
            enable = true;
            plugins = ["git"];
          };
          plugins = [
            {
              name = "you-should-use";
              src = "${pkgs.zsh-you-should-use}/share/zsh/plugins/you-should-use";
            }
          ];
          shellAliases = {
            ll = "ls -l";
            update = "mcli switch";
            garbage = "mcli clean";
            gs = "git status";
            ga = "git add .";
            gc = "git commit -m";
            gp = "git push";
          };
          initContent = ''
            # Quiet direnv: hide the per-variable load log
            export DIRENV_LOG_FORMAT=""
          '';
        };
      };

    starship.homeManager = {
      programs.starship = {
        enable = true;
        presets = ["nerd-font-symbols"];
        settings = {
          add_newline = false;
          hostname.ssh_only = false;
        };
      };
    };

    eza.homeManager = {
      programs.eza = {
        enable = true;
        icons = "auto";
        git = true;
        extraOptions = ["--group-directories-first" "--header"];
      };
    };

    bat.homeManager =
      { pkgs, ... }:
      {
        programs.bat = {
          enable = true;
          config = {
            theme = "TwoDark";
            style = "numbers,changes,header";
            italic-text = "always";
          };
          extraPackages = with pkgs.bat-extras; [batman batpipe batdiff batwatch];
        };
        home.shellAliases = {
          cat = "bat";
          man = "batman";
        };
      };

    fzf.homeManager =
      { options, pkgs, ... }:
      let
        widgets = {
          fileWidget = {
            command = "fd --type f --strip-cwd-prefix --hidden --exclude .git";
            options = [ "--preview '${lib.getExe pkgs.bat} --color=always --line-range :500 {}'" ];
          };
          changeDirWidget.command = "fd --type d --strip-cwd-prefix --hidden --exclude .git";
          historyWidget.options = [
            "--sort"
            "--exact"
          ];
        };
      in
      {
        home.packages = [ pkgs.fd ];
        programs.fzf = {
          enable = true;
          defaultCommand = "fd --type f --strip-cwd-prefix --hidden --exclude .git";
        }
        # Home Manager 26.11 renamed fileWidgetCommand -> fileWidget.command etc.
        # Malenia runs the 26.05 release, so use whichever names exist.
        // (
          if options.programs.fzf ? fileWidget then
            widgets
          else
            {
              fileWidgetCommand = widgets.fileWidget.command;
              fileWidgetOptions = widgets.fileWidget.options;
              changeDirWidgetCommand = widgets.changeDirWidget.command;
              historyWidgetOptions = widgets.historyWidget.options;
            }
        );
      };

    zoxide.homeManager = {
      programs.zoxide.enable = true;
      home.sessionVariables._ZO_FZF_OPTS = "--exact --no-sort";
    };

    tmux.homeManager = {
      programs.tmux = {
        enable = true;
        clock24 = true;
        keyMode = "vi";
      };
    };

    pay-respects.homeManager = {
      programs.pay-respects.enable = true;
    };

    direnv.homeManager = {
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };

    fastfetch.homeManager = {
      programs.fastfetch = {
        enable = true;
        settings = {
          logo.padding = {
            top = 1;
            left = 2;
            right = 4;
          };
          display = {
            separator = "  ";
            key.width = 14;
            percent.type = 3;
            bar = {
              char = {
                elapsed = "■";
                total = "□";
              };
              width = 12;
            };
          };
          modules = [
        "break",
        {
            "type": "custom",
            "format": "\u001b[90m┌──────────────────────Hardware──────────────────────┐"
        },
        {
            "type": "host",
            "key": "󰌢  PC",
            "keyColor": "green"
        },
        {
            "type": "cpu",
            "key": "│ ├󰻠 ",
            "keyColor": "green"
        },
        {
            "type": "gpu",
            "key": "│ ├󰍹 ",
            "keyColor": "green"
        },
        {
            "type": "memory",
            "key": "│ ├󰑭 ",
            "keyColor": "green"
        },
        {
            "type": "disk",
            "key": "└ └󰋊 ",
            "keyColor": "green"
        },
        {
            "type": "custom",
            "format": "\u001b[90m└────────────────────────────────────────────────────┘"
        },
        "break",
        {
            "type": "custom",
            "format": "\u001b[90m┌──────────────────────Software──────────────────────┐"
        },
        {
            "type": "os",
            "key": "  OS",
            "keyColor": "yellow"
        },
        {
            "type": "kernel",
            "key": "│ ├󰌽 ",
            "keyColor": "yellow"
        },
        {
            "type": "bios",
            "key": "│ ├󰖡 ",
            "keyColor": "yellow"
        },
        {
            "type": "packages",
            "key": "│ ├󰏗 ",
            "keyColor": "yellow"
        },
        {
            "type": "shell",
            "key": "└ └󰞷 ",
            "keyColor": "yellow"
        },
        "break",
        {
            "type": "de",
            "key": "󰧨  WM",
            "keyColor": "blue"
        },
        {
            "type": "lm",
            "key": "│ ├󰍁 ",
            "keyColor": "blue"
        },
        {
            "type": "wm",
            "key": "│ ├󱂬 ",
            "keyColor": "blue"
        },
        {
            "type": "wmtheme",
            "key": "│ ├󰉦 ",
            "keyColor": "blue"
        },
        {
            "type": "terminal",
            "key": "└ └󰆍 ",
            "keyColor": "blue"
        },
        {
            "type": "custom",
            "format": "\u001b[90m└────────────────────────────────────────────────────┘"
        },
        "break",
        {
            "type": "custom",
            "format": "\u001b[90m┌────────────────────Uptime / Age / DT────────────────────┐"
        },
        {
            "type": "command",
            "key": "  ›  OS Age  ",
            "keyColor": "magenta",
            "text": "birth_install=$(stat -c %W /); current=$(date +%s); time_progression=$((current - birth_install)); days_difference=$((time_progression / 86400)); echo $days_difference days"
        },
        {
            "type": "uptime",
            "key": "  ›  Uptime  ",
            "keyColor": "magenta"
        },
        {
            "type": "datetime",
            "key": "  ›  DateTime  ",
            "keyColor": "magenta"
        },
        {
            "type": "custom",
            "format": "\u001b[90m└─────────────────────────────────────────────────────────┘"
        },
        {
            "type": "colors",
            "paddingLeft": 2,
            "symbol": "circle"
          ];
        };
      };
    };
  };
}
