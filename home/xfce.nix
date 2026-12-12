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

    # 底部单面板 56px：Whisker + Docklike + 通知 + 音量 + 托盘 + Onboard + 时钟。
    # 面板位置和插件顺序以 GUI 当前配置为准；icon-size=0 表示自动，不再强行 40。
    "xfce4-panel" = {
      panels = [ 1 ];
      "panels/dark-mode" = true;
      "panels/panel-1/position" = "p=8;x=960;y=1051";
      "panels/panel-1/length" = 100.0;
      "panels/panel-1/size" = {
        type = "uint";
        value = 56;
      };
      "panels/panel-1/icon-size" = {
        type = "uint";
        value = 0;
      };
      "panels/panel-1/border-width" = {
        type = "uint";
        value = 0;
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
        15
        13
        19
        14
        20
        18
        22
        16
      ];

      "plugins/plugin-10" = "whiskermenu";
      "plugins/plugin-10/view-mode" = 0;
      "plugins/plugin-10/button-single-row" = true;
      "plugins/plugin-10/show-button-title" = false;
      # 4 = 64px，3 = 48px；默认的 3/2 只有 48/32。
      "plugins/plugin-10/launcher-icon-size" = 4;
      "plugins/plugin-10/category-icon-size" = 3;
      "plugins/plugin-10/menu-width" = 720;
      "plugins/plugin-10/menu-height" = 600;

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
      "plugins/plugin-15/symbolic-icons" = true;
      "plugins/plugin-15/single-row" = false;
      "plugins/plugin-15/menu-is-primary" = false;
      "plugins/plugin-15/icon-size" = 0;

      "plugins/plugin-16" = "clock";
      "plugins/plugin-16/mode" = {
        type = "uint";
        value = 2;
      };
      "plugins/plugin-16/digital-layout" = {
        type = "uint";
        value = 3;
      };
      "plugins/plugin-16/digital-time-font" = "JetBrainsMono Nerd Font 14";
      "plugins/plugin-16/digital-date-format" = "%m-%d %a";
      "plugins/plugin-16/tooltip-format" = "%A %d %B %Y";
      "plugins/plugin-16/show-seconds" = false;
      "plugins/plugin-16/show-week-numbers" = true;

      "plugins/plugin-18" = "showdesktop";

      "plugins/plugin-19" = "xfce4-clipman-plugin";
      "plugins/plugin-20" = "screenshooter";

      # Onboard 屏幕键盘的显示/隐藏按钮，放在时钟左侧。
      "plugins/plugin-22" = "launcher";
      "plugins/plugin-22/items" = [ "onboard-toggle.desktop" ];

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

  # 面板 clipman 插件自己持有 org.xfce.clipman；用户 autostart 会再拉起一个
  # daemon，触发“剪贴板管理器已经运行”弹窗。系统 autostart 已是 Hidden=true，
  # 这里清掉用户目录下的两个 autostart，只保留面板插件单实例。
  home.activation.cleanupClipmanAutostart = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run rm -f "$HOME/.config/autostart/xfce4-clipman.desktop"
    run rm -f "$HOME/.config/autostart/xfce4-clipman-plugin-autostart.desktop"
  '';
}
