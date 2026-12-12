{ lib, pkgs, ... }:

{
  # 这台机器长期当客厅播放器/显示器使用：**屏幕保持常亮**，不进 DPMS 休眠。
  # 因此只能关掉 DPMS，不能把 sleep/off 调大——只要 dpms-enabled 为 true，
  # 到时仍会熄屏。
  xfconf.settings = {
    "xfce4-power-manager" = {
      "xfce4-power-manager/dpms-enabled" = false;
      # 显式写入超时值仅作记录：dpms-enabled=false 时它们不生效。
      "xfce4-power-manager/dpms-on-ac-sleep" = 0;
      "xfce4-power-manager/dpms-on-ac-off" = 0;
    };

    # XFCE 默认快捷键之外，给 agent/远程操作留稳定入口。
    "xfce4-keyboard-shortcuts" = {
      "commands/custom/<Primary><Alt>t" = "alacritty";
      "commands/custom/<Super>space" = "xfce4-popup-whiskermenu";
    };

    # 顶部单面板：Whisker + Docklike + 通知 + 音量 + 托盘 + 时钟 + 会话 + 显示桌面。
    # 旧 plugin-1..9 不再出现在 plugin-ids 里，保留其配置无副作用。
    "xfce4-panel" = {
      panels = [ 1 ];
      "panels/dark-mode" = true;
      "panels/panel-1/position" = "p=6;x=0;y=0";
      "panels/panel-1/length" = 100.0;
      "panels/panel-1/size" = {
        type = "uint";
        value = 36;
      };
      "panels/panel-1/icon-size" = {
        type = "uint";
        value = 24;
      };
      "panels/panel-1/mode" = {
        type = "uint";
        value = 0;
      };
      "panels/panel-1/position-locked" = true;
      "panels/panel-1/autohide-behavior" = {
        type = "uint";
        value = 0;
      };
      "panels/panel-1/plugin-ids" = [
        10
        11
        12
        19
        20
        13
        14
        15
        21
        16
        17
        18
      ];

      "plugins/plugin-10" = "whiskermenu";
      "plugins/plugin-10/view-mode" = 0;
      "plugins/plugin-10/button-single-row" = true;
      "plugins/plugin-10/show-button-title" = false;
      "plugins/plugin-10/launcher-icon-size" = 3;
      "plugins/plugin-10/category-icon-size" = 2;
      "plugins/plugin-10/menu-width" = 600;
      "plugins/plugin-10/menu-height" = 520;

      "plugins/plugin-11" = "docklike";

      "plugins/plugin-12" = "separator";
      "plugins/plugin-12/expand" = true;
      "plugins/plugin-12/style" = {
        type = "uint";
        value = 0;
      };

      "plugins/plugin-13" = "notification-plugin";

      "plugins/plugin-14" = "pulseaudio";
      "plugins/plugin-14/enable-keyboard-shortcuts" = true;
      "plugins/plugin-14/play-sound" = false;
      "plugins/plugin-14/volume-max" = {
        type = "uint";
        value = 100;
      };
      "plugins/plugin-14/volume-step" = {
        type = "uint";
        value = 1;
      };

      "plugins/plugin-15" = "systray";
      "plugins/plugin-15/square-icons" = true;
      "plugins/plugin-15/symbolic-icons" = false;
      "plugins/plugin-15/single-row" = false;
      "plugins/plugin-15/menu-is-primary" = false;

      "plugins/plugin-16" = "clock";
      "plugins/plugin-16/mode" = {
        type = "uint";
        value = 2;
      };
      "plugins/plugin-16/digital-layout" = {
        type = "uint";
        value = 3;
      };
      "plugins/plugin-16/digital-time-font" = "JetBrainsMono Nerd Font 11";
      "plugins/plugin-16/digital-date-format" = "%m-%d %a";
      "plugins/plugin-16/tooltip-format" = "%A %d %B %Y";
      "plugins/plugin-16/show-seconds" = false;
      "plugins/plugin-16/show-week-numbers" = true;

      "plugins/plugin-17" = "actions";
      # 0 = 直接显示动作按钮；默认的菜单样式会显示用户名（Qanix）。
      "plugins/plugin-17/appearance" = {
        type = "uint";
        value = 0;
      };
      "plugins/plugin-17/items" = [
        "+lock-screen"
        "+logout"
        "+restart"
        "+shutdown"
      ];

      "plugins/plugin-18" = "showdesktop";

      "plugins/plugin-19" = "xfce4-clipman-plugin";
      "plugins/plugin-20" = "screenshooter";
      "plugins/plugin-21" = "cpugraph";

      # Clipman 的配置在 xfce4-panel 的 /plugins/clipman 下。
      # 保存历史、启用主选择区、按时间顺序排列，适合复制命令输出。
      "plugins/clipman/settings/max-texts-in-history" = 50;
      "plugins/clipman/settings/max-images-in-history" = 5;
      "plugins/clipman/settings/save-on-quit" = true;
      "plugins/clipman/settings/add-primary-clipboard" = true;
      "plugins/clipman/settings/persistent-primary-clipboard" = true;
      "plugins/clipman/tweaks/reorder-items" = false;
      "plugins/clipman/tweaks/popup-at-pointer" = true;
    };
  };

  # xfconf 写入后，运行中的面板需要重启才会重新读取插件列表。
  home.activation.xfcePanelReload = lib.hm.dag.entryAfter [ "xfconfSettings" ] ''
    if [ -n "''${DISPLAY:-}" ] && ${pkgs.procps}/bin/pgrep -u "$USER" -x xfce4-panel >/dev/null 2>&1; then
      run ${pkgs.xfce4-panel}/bin/xfce4-panel -r || true
    fi
  '';

  # Clipman 的桌面文件带 OnlyShowIn=XFCE，直接链到用户 autostart，
  # 不接管 ~/.config/autostart 整个目录，避免覆盖已有 EasyEffects/onboard 条目。
  home.file.".config/autostart/xfce4-clipman.desktop".source =
    "${pkgs.xfce4-clipman-plugin}/share/applications/xfce4-clipman.desktop";
}
