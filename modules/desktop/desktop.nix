{ pkgs, ... }:

{
  # X11 + XFCE。lightdm 的选项仍是 services.xserver.displayManager.lightdm
  # （模块只重命名了 autoLogin.*），不要改成 services.displayManager.lightdm。
  services = {
    xserver = {
      enable = true;
      desktopManager.xfce.enable = true;
      displayManager.lightdm.enable = true;

      autoRepeatDelay = 200;
      autoRepeatInterval = 30;

      # variant 的 default 是空串，不写；layout 显式保留（default 也是 us，写明意图）。
      xkb.layout = "us";

      # 注：外接接口名称可通过 xrandr 查看后修改
      xrandrHeads = [
        {
          output = "HDMI-2";
          primary = true;
          monitorConfig = ''
            Option "PreferredMode" "1920x1080"
          '';
        }
      ];
    };

    displayManager = {
      defaultSession = "xfce";
      autoLogin.enable = true;
      autoLogin.user = "qanix";
    };

    # Keyring：模块会自己设 security.pam.services.login.enableGnomeKeyring。
    gnome.gnome-keyring.enable = true;
  };

  # XFCE 外观与面板插件；主题/图标/光标包放系统层，
  # 这样 LightDM 和 Flatpak 也能在 /run/current-system/sw 下找到。
  # （用户层那份由 home.pointerCursor / gtk 注入，用途不同，不要删这里的。）
  environment.systemPackages = with pkgs; [
    xfce4-pulseaudio-plugin # Volume applet for the panel
    xfce4-whiskermenu-plugin # Modern application menu
    xfce4-clipman-plugin # Clipboard manager (X11)
    xfce4-docklike-plugin # Modern dock-style taskbar
    (catppuccin-gtk.override {
      variant = "mocha";
      accents = [ "mauve" ];
    })
    papirus-icon-theme
    bibata-cursors
  ];

  # HM 的 xfconf 模块要求系统层启用 xfconf。
  programs.xfconf.enable = true;
  programs.seahorse.enable = true;

  # 少量 Qt 应用跟随深色主题；Qt 不做完整 Catppuccin 移植。
  qt = {
    enable = true;
    style = "adwaita-dark";
  };

  # Docklike 的默认配置：插件运行时会写 ~/.config/xfce4/panel/docklike-<id>.rc，
  # 所以这里只放 XDG_CONFIG_DIRS 下的默认文件，避免只读 symlink 妨碍插件保存。
  environment.etc."xdg/xfce4/panel/docklike.rc".text = ''
    [user]
    pinned=firefox;bilibili;spotify;alacritty;
    showPreviews=true
    previewWidth=320
    previewHeight=200
    showWindowCount=false
    indicatorColorFromTheme=true
  '';
}
