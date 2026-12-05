{ pkgs, ... }:

{
  # 所有 shell 共享的别名（bash / zsh / fish 都会生效）
  # 运维最常用的几件事：重建、求值、看音频链路、查日志、回滚。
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
    nfmt = "nixfmt /home/qanix/nixos-macmini71";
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
  };

  programs.bash = {
    enable = true;
    enableCompletion = true;
    shellAliases = {
      k = "kubectl";
    };
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    shellAliases = {
      ls = "lsd";
    };
    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
      ];
      theme = "robbyrussell";
    };
  };

  programs.fish = {
    enable = true;
    plugins = [
      # Enable a plugin (here grc for colorized command output) from nixpkgs
      { name = "grc"; src = pkgs.fishPlugins.grc.src; }
    ];
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
  };

  # zellij：终端复用器。默认不自动接管新终端，手动 `zellij` 启动，
  # 断线重连后 `zellij attach` 恢复；会话由 linger 保活。
  programs.zellij = {
    enable = true;
  };

  # direnv + nix-direnv：进入含 .envrc（use flake）的目录自动加载开发环境
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
