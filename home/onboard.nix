{ pkgs, ... }:

let
  # 面板按钮：优先切换现有 Onboard 窗口；没有进程时启动并显示。
  # Onboard 窗口是 override-redirect，wmctrl 看不到，所以用 xdotool 按窗口名找。
  onboard-toggle = pkgs.writeShellScriptBin "onboard-toggle" ''
    set -u
    XDOTOOL=${pkgs.xdotool}/bin/xdotool

    search_all() {
      $XDOTOOL search --all --name '^Onboard$' 2>/dev/null || true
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

    ids="$(search_all)"
    if [ -z "$ids" ]; then
      ${pkgs.onboard}/bin/onboard --startup-delay=0 >/dev/null 2>&1 &
      for _ in 1 2 3 4 5 6 7 8 9 10; do
        sleep 0.5
        ids="$(search_all)"
        [ -n "$ids" ] && break
      done
      for id in $ids; do
        $XDOTOOL windowmap "$id" 2>/dev/null || true
      done
      exit 0
    fi

    if keyboard_visible; then
      for id in $ids; do
        $XDOTOOL windowunmap "$id" 2>/dev/null || true
      done
    else
      for id in $ids; do
        $XDOTOOL windowmap "$id" 2>/dev/null || true
      done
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
