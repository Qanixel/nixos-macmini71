{ pkgs, ... }:

{
  # 所有 shell 共享的别名（bash / zsh / fish 都会生效）。
  # 登录与交互 shell 是 fish；zsh 保留给脚本与 Agent 的非交互工具链。
  home.shellAliases = {
    # —— nixos-rebuild ——
    nu = "sudo nixos-rebuild switch --flake /home/qanix/nixos-macmini71#Macmini";
    nt = "sudo nixos-rebuild test --flake /home/qanix/nixos-macmini71#Macmini";
    nb = "sudo nixos-rebuild boot --flake /home/qanix/nixos-macmini71#Macmini";
    nroll = "sudo nixos-rebuild switch --rollback";
    ngen = "nixos-rebuild list-generations";
    # 只求值不构建：改完配置先用它确认 flake 能展开
    nev = "nix eval --raw /home/qanix/nixos-macmini71#nixosConfigurations.Macmini.config.system.build.toplevel.drvPath";
    ncheck = "nix flake check /home/qanix/nixos-macmini71";
    # 等价于 just fmt：会跳过 hardware-configuration.nix（R8）
    nfmt = "just --justfile /home/qanix/nixos-macmini71/justfile fmt";
    nup = "nix flake update --flake /home/qanix/nixos-macmini71";

    # —— 仓库 ——
    ncd = "cd /home/qanix/nixos-macmini71";
    nst = "git -C /home/qanix/nixos-macmini71 status --short --branch";
    ndiff = "git -C /home/qanix/nixos-macmini71 diff";
    npush = "git -C /home/qanix/nixos-macmini71 push origin main";

    # —— 音频排查（本机没有 pactl，用 wpctl）——
    ees = "systemctl --user status easyeffects --no-pager";
    eer = "systemctl --user restart easyeffects";
    eel = "journalctl --user -u easyeffects -b --no-pager -n 50";
    eec = "wpctl status | grep -E 'ee_soe_|easyeffects_sink|DAC'";
    eev = "wpctl get-volume @DEFAULT_AUDIO_SINK@";
    eedb = "cat ~/.config/easyeffects/db/autogainrc ~/.config/easyeffects/db/compressorrc ~/.config/easyeffects/db/limiterrc";
    eep = "cat ~/.local/share/easyeffects/output/Macmini.json";
    # 列出每个应用自己的流音量（不同软件默认音量差异、B 站被存成 152% 就看这里）
    sv = "wpctl status | sed -n '/Streams/,$p'";
    svs = "grep -oE 'application.name:[^=]*=\\{[^}]*\\}' ~/.local/state/wireplumber/stream-properties";

    # —— 系统状态 ——
    zr = "zramctl; swapon --show";
    pw = "powertop --time=30";

    ls = "lsd";
    vim = "nvim";
  };

  # bash：仅作兼容层（脚本 shebang 常见 #!/bin/bash）。
  # zsh：脚本、Agent 的非交互 shell、以及偶尔手动 `zsh`。
  # fish：登录 / 交互 shell。
  programs = {
    # enableCompletion 的 default 是 true，不写。
    bash.enable = true;

    zsh = {
      enable = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
    };

    fish = {
      enable = true;
      interactiveShellInit = "set -g fish_greeting ''";
      plugins = [
        # 彩色命令输出
        {
          name = "grc";
          src = pkgs.fishPlugins.grc.src;
        }
        # fzf 的 Ctrl+R / Ctrl+T 绑定
        {
          name = "fzf-fish";
          src = pkgs.fishPlugins.fzf-fish.src;
        }
        # git + fzf 的交互命令
        {
          name = "forgit";
          src = pkgs.fishPlugins.forgit.src;
        }
        # 括号/引号自动配对
        {
          name = "autopair";
          src = pkgs.fishPlugins.autopair.src;
        }
      ];
    };

    # fzf 自带包注入，不要在 home/packages.nix 再列一次。
    # enable{Fish,Zsh,Bash}Integration 的 default 取自 home.shell.enable*Integration（都为 true），
    # 系统里只装了 fish/zsh/bash 三种 shell，因此这三个开关不必逐个写。
    fzf.enable = true;

    zoxide.enable = true;

    # zellij：终端复用器。默认不自动接管新终端，手动 `zellij` 启动，
    # 断线重连后 `zellij attach` 恢复；会话由 linger 保活。
    # 包由模块自动注入，不要在 home/packages.nix 再列一次。
    zellij = {
      enable = true;

      # X11 剪贴板走 xclip；Wayland 的 wl-copy 在 XFCE 会话里不可用。
      # copy_on_select 让鼠标选中即复制，适合 agent 抓取输出。
      extraConfig = ''
        copy_command "xclip -selection clipboard"
        copy_clipboard "system"
        copy_on_select true
        mouse_mode true
        scroll_buffer_size 50000
        show_startup_tips false
        show_release_notes false
        default_shell "fish"
      '';
    };

    # direnv + nix-direnv：进入含 .envrc（use flake）的目录自动加载开发环境
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
  };
}
