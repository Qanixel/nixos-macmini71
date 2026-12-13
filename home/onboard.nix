{ lib, pkgs, ... }:

let
  # 面板按钮走 Onboard 自己的 D-Bus 接口切换可见性，不再靠窗口几何猜。
  # 接口：org.onboard.Onboard / /org/onboard/Onboard/Keyboard
  # 方法：Show() / Hide() / ToggleVisible()；只读属性 Visible。
  onboard-toggle = pkgs.writeShellScriptBin "onboard-toggle" ''
    set -u
    GDBUS=${pkgs.glib}/bin/gdbus

    toggle() {
      $GDBUS call --session \
        --dest org.onboard.Onboard \
        --object-path /org/onboard/Onboard/Keyboard \
        --method org.onboard.Onboard.Keyboard.ToggleVisible
    }

    if ! toggle >/dev/null 2>&1; then
      # Onboard 未运行且 D-Bus 激活失败：直接拉起，按钮不会「没反应」。
      ${pkgs.onboard}/bin/onboard --startup-delay=0 >/dev/null 2>&1 &
    fi
  '';
in
{
  home = {
    packages = [ onboard-toggle ];

    # HM 的文件改名机制在 ~/.config/autostart 留下一个 48 字节的空壳 .backup，清掉。
    activation.cleanupOnboardAutostartBackup = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run rm -f "$HOME/.config/autostart/onboard-autostart.desktop.backup"
    '';

    # 覆盖包自带的 onboard-autostart.desktop；同名 + Override 才会被 XFCE 采用。
    file.".config/autostart/onboard-autostart.desktop".text = ''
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
  };

  # 鼠标优先：Onboard 登录后显示，面板 launcher 显示/隐藏；不显示 systray 状态图标。
  # 包自带的 gschema.override 把 docking-enabled / force-to-top 设成 true，
  # 这里显式覆盖成鼠标优先的行为。window-decoration 的 schema 默认已是 false、
  # 包内 override 也没动它，所以不再重复声明。
  dconf.settings = {
    "org/onboard" = {
      show-status-icon = false;
      start-minimized = false;
    };
    "org/onboard/window" = {
      force-to-top = true;
      window-state-sticky = true;
      docking-enabled = false;
    };
    "org/onboard/window/landscape" = {
      x = 1175;
      y = 754;
      width = 700;
      height = 205;
    };
  };
}
