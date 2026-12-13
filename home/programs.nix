_:

{
  programs = {
    # git 相关配置
    git = {
      enable = true;
      settings.user = {
        name = "Qanix";
        email = "Qanix@outlook.it";
      };
    };

    # 启用 starship，这是一个漂亮的 shell 提示符
    starship = {
      enable = true;
      # catppuccin-powerline 预设：与桌面/编辑器配色一致，使用 Nerd Font 图标。
      presets = [ "catppuccin-powerline" ];
      # 自定义配置
      settings = {
        add_newline = false;
        aws.disabled = true;
        gcloud.disabled = true;
        line_break.disabled = true;
      };
    };

    # bun：JavaScript/TypeScript 运行时 + 包管理器（nixpkgs 提供上游预编译
    # 的 bun-linux-x64-baseline，不触发本地编译）。
    bun = {
      enable = true;
      # bun 1.2 起默认写文本 bun.lock（不再是二进制 bun.lockb），
      # 因此不需要 home-manager 往 git 里塞 *.lockb 的 diff 配置。
      enableGitIntegration = false;
      settings.telemetry = false;
    };

    # lazygit：终端里的 git TUI。home-manager 会生成 `lg` 别名。
    lazygit = {
      enable = true;
      settings = {
        gui = {
          nerdFonts = true; # 已安装 JetBrainsMono Nerd Font
          language = "zh-CN";
          theme.lightTheme = false;
        };
        git.paging.colorArg = "always";
      };
    };

    # nix-index + comma：查文件属于哪个包、临时运行未安装命令。
    # 数据库由 flake input nix-index-database 提供，避免在本机重建索引。
    nix-index = {
      enable = true;
      symlinkToCacheHome = true;
    };
    nix-index-database.comma.enable = true;

    # alacritty - 一个跨平台终端，带 GPU 加速功能
    alacritty = {
      enable = true;
      # 自定义配置
      settings = {
        env.TERM = "xterm-256color";
        font.size = 12;
        # 粗体用亮色：这个键属于 [colors] 段，写在 [font] 下会被 alacritty
        # 当成未知键忽略（启动时报 Unused config key）。
        colors.draw_bold_text_with_bright_colors = true;
        scrolling.multiplier = 5;
        selection.save_to_clipboard = true;
      };
    };
  };
}
