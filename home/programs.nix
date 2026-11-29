{ ... }:

{
  # git 相关配置
  programs.git = {
    enable = true;
    settings.user.name = "Qanix";
    settings.user.email = "Qanix@outlook.it";
  };

  # 启用 starship，这是一个漂亮的 shell 提示符
  programs.starship = {
    enable = true;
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
  programs.bun = {
    enable = true;
    # bun 1.2 起默认写文本 bun.lock（不再是二进制 bun.lockb），
    # 因此不需要 home-manager 往 git 里塞 *.lockb 的 diff 配置。
    enableGitIntegration = false;
    settings.telemetry = false;
  };

  # lazygit：终端里的 git TUI。home-manager 会生成 `lg` 别名。
  programs.lazygit = {
    enable = true;
    settings = {
      gui.nerdFonts = false; # 本机没有装 Nerd Font
      gui.language = "zh-CN";
      gui.theme.lightTheme = false;
      git.paging.colorArg = "always";
    };
  };

  # alacritty - 一个跨平台终端，带 GPU 加速功能
  programs.alacritty = {
    enable = true;
    # 自定义配置
    settings = {
      env.TERM = "xterm-256color";
      font = {
        size = 12;
        draw_bold_text_with_bright_colors = true;
      };
      scrolling.multiplier = 5;
      selection.save_to_clipboard = true;
    };
  };
}
