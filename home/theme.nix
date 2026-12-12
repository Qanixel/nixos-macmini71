{ config, pkgs, ... }:

let
  # Catppuccin 只用于 GTK；它的 xfwm4 目录只有 themerc、没有边框 PNG，
  # 直接拿来当窗口主题会完全没有标题栏。窗口边框改用 xfwm4 自带的完整 Default。
  catppuccin = pkgs.catppuccin-gtk.override {
    variant = "mocha";
    accents = [ "mauve" ];
  };
in
{
  gtk = {
    enable = true;
    theme = {
      name = "catppuccin-mocha-mauve-standard";
      package = catppuccin;
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
    font = {
      name = "Noto Sans CJK SC";
      size = 10;
    };
    gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4.extraConfig.gtk-application-prefer-dark-theme = true;
  };

  home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  # XFCE 自己读 xsettings/xfwm4，不读 GTK 的 settings.ini；
  # 所以同一套值在两边都写，保证 GTK 应用和 XFCE 面板/窗口一致。
  xfconf.settings = {
    xsettings = {
      "Net/ThemeName" = "catppuccin-mocha-mauve-standard";
      "Net/IconThemeName" = "Papirus-Dark";
      "Gtk/CursorThemeName" = "Bibata-Modern-Ice";
      "Gtk/CursorThemeSize" = 24;
      "Gtk/FontName" = "Noto Sans CJK SC 10";
      "Gtk/MonospaceFontName" = "JetBrainsMono Nerd Font 10";
      "Xft/DPI" = 100;
      "Xfce/LastCustomDPI" = 100;
    };

    xfwm4 = {
      "general/theme" = "Default";
      "general/title_font" = "Noto Sans CJK SC Bold 12";
    };

    xfce4-desktop = {
      "backdrop/screen0/monitorHDMI-2/workspace0/last-image" =
        "${config.home.homeDirectory}/.local/share/wallpapers/xiaohei-tv.png";
      "backdrop/screen0/monitorHDMI-2/workspace0/image-style" = 5;
    };
  };

  home.file.".local/share/wallpapers/xiaohei-tv.png".source = ../assets/wallpapers/xiaohei-tv.png;
}
