{ pkgs, ... }:

let
  # 面板按钮：只切换 700×205 的主键盘窗口；Onboard 还有 10×10/20×20 辅助窗口，
  # 一起 map 会在屏幕中央冒出小窗，所以辅助窗口只在隐藏时清理，不再显示。
  onboard-toggle = pkgs.writeShellScriptBin "onboard-toggle" ''
    set -u
    XDOTOOL=${pkgs.xdotool}/bin/xdotool

    search_all() {
      $XDOTOOL search --all --name '^Onboard$' 2>/dev/null || true
    }

    keyboard_ids() {
      for w in $(search_all); do
        width=$($XDOTOOL getwindowgeometry --shell "$w" 2>/dev/null | awk -F= '/^WIDTH=/{print $2}')
        if [ -n "$width" ] && [ "$width" -gt 300 ]; then
          echo "$w"
        fi
      done
    }

    keyboard_visible() {
      for w in $($XDOTOOL search --onlyvisible --name '^Onboard$' 2>/dev/null); do
        width=$($XDOTOOL getwindowgeometry --shell "$w" 2>/dev/null | awk -F= '/^WIDTH=/{print $2}')
        if [ -n "$width" ] && [ "$width" -gt 300 ]; then
          return 0
        fi
      done
      return 1
    }

    hide_all() {
      for id in $(search_all); do
        $XDOTOOL windowunmap "$id" 2>/dev/null || true
      done
    }

    show_keyboard() {
      for id in $(keyboard_ids); do
        $XDOTOOL windowmap "$id" 2>/dev/null || true
      done
    }

    kids="$(keyboard_ids)"
    if [ -z "$kids" ]; then
      ${pkgs.onboard}/bin/onboard --startup-delay=0 >/dev/null 2>&1 &
      for _ in 1 2 3 4 5 6 7 8 9 10; do
        sleep 0.5
        kids="$(keyboard_ids)"
        [ -n "$kids" ] && break
      done
      if [ -n "$kids" ]; then
        show_keyboard
        for id in $(search_all); do
          if printf '%s\n' "$kids" | grep -qx "$id"; then
            continue
          fi
          $XDOTOOL windowunmap "$id" 2>/dev/null || true
        done
      fi
      exit 0
    fi

    if keyboard_visible; then
      hide_all
    else
      show_keyboard
    fi
  '';
in
{
  home.packages = [ onboard-toggle ];

  # 鼠标优先：Onboard 登录后显示，面板 launcher 显示/隐藏；不再显示 systray 状态图标。
  dconf.settings = {
    "org/onboard" = {
      show-status-icon = false;
      start-minimized = false;
    };
    "org/onboard/window" = {
      force-to-top = true;
      window-state-sticky = true;
      docking-enabled = false;
      window-decoration = false;
    };
    "org/onboard/window/landscape" = {
      x = 1175;
      y = 754;
      width = 700;
      height = 205;
    };
  };

  xdg.dataFile."applications/onboard-toggle.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Onboard 屏幕键盘
    Comment=显示或隐藏屏幕键盘
    Exec=onboard-toggle
    Icon=onboard
    Terminal=false
    Categories=Utility;
    StartupNotify=false
  '';

  # 覆盖包自带的 onboard-autostart.desktop；同名 + Override 才会被 XFCE 采用。
  home.file.".config/autostart/onboard-autostart.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Onboard
    Comment=On-screen keyboard
    Exec=onboard --startup-delay=3.0
    Icon=onboard
    Terminal=false
    OnlyShowIn=XFCE;
    X-XFCE-Autostart-Override=true
  '';
}
