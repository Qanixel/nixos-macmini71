{ pkgs, ... }: {

  # Enable the X11 windowing system
  services.xserver.enable = true;

  # Enable the Xfce Desktop Environment
  services.xserver.desktopManager.xfce.enable = true;

  # Configure the Display Manager (e.g., LightDM is standard for Xfce)
  services.displayManager.defaultSession = "xfce";
  services.xserver.displayManager.lightdm.enable = true;

  # XFCE 外观与面板插件；主题/图标/光标包放系统层，
  # 这样 LightDM 和 Flatpak 也能在 /run/current-system/sw 下找到。
  environment.systemPackages = with pkgs; [
    xfce4-pulseaudio-plugin # Volume applet for the panel
    xfce4-whiskermenu-plugin # Modern application menu
    xfce4-clipman-plugin # Clipboard manager (X11)
    xfce4-docklike-plugin # Modern dock-style taskbar
    xfce4-cpugraph-plugin # CPU graph panel plugin
    (catppuccin-gtk.override {
      variant = "mocha";
      accents = [ "mauve" ];
    })
    papirus-icon-theme
    bibata-cursors
  ];

  # HM 的 xfconf 模块要求系统层启用 xfconf。
  programs.xfconf.enable = true;

  # 少量 Qt 应用跟随深色主题；Qt 不做完整 Catppuccin 移植。
  qt.enable = true;
  qt.style = "adwaita-dark";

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

  services.displayManager.autoLogin.enable = true;
  services.displayManager.autoLogin.user = "qanix";

  # Keyring
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
  programs.seahorse.enable = true;

  services.xserver.autoRepeatDelay = 200;
  services.xserver.autoRepeatInterval = 30;

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # 注：若外接接口名称可通过 xrandr 查看后修改
  services.xserver.xrandrHeads = [
    {
      output = "HDMI-2";
      primary = true;
      monitorConfig = ''
        Option "PreferredMode" "1920x1080"
      '';
    }
  ];
}
