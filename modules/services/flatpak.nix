{ pkgs, ... }:

{
  # 声明式管理：nix-flatpak 在 system activation 时安装/卸载/更新。
  # 新增应用必须写进 packages；GUI 里临时安装的会被 uninstallUnmanaged 清掉。
  services.flatpak = {
    enable = true;
    packages = [
      "com.github.KRTirtho.Spotube"
      "de.haeckerfelix.Shortwave"
      "io.freetubeapp.FreeTube"
    ];
    uninstallUnmanaged = true;
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };

  environment.systemPackages = [ pkgs.gnome-software ];

  # XFCE 环境下的 XDG Portal 关键修复
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "gtk"; # 强制要求 Flatpak 使用 GTK 后端
  };

  # 注意：不要手写 XDG_DATA_DIRS。flatpak 模块已经会追加
  # /var/lib/flatpak/exports/share 和 ~/.local/share/flatpak/exports/share，
  # 再写一次会在 /etc/set-environment 里出现重复路径。
}
