repo := `git rev-parse --show-toplevel`

default:
  @just --list

# 语法 + 格式 + 求值；不构建
check:
  nix-instantiate --parse $(git -C {{repo}} ls-files --cached --others --exclude-standard '*.nix') >/dev/null
  nixfmt --check $(git -C {{repo}} ls-files --cached --others --exclude-standard '*.nix' | grep -v hardware-configuration.nix)
  nix eval --raw {{repo}}#nixosConfigurations.Macmini.config.system.build.toplevel.drvPath >/dev/null

# 真构建；慢，避开 21:45
build:
  nix build --no-link {{repo}}#nixosConfigurations.Macmini.config.system.build.toplevel

# 原地格式化；跳过 nixos-generate-config 的生成文件
fmt:
  nixfmt $(git -C {{repo}} ls-files --cached --others --exclude-standard '*.nix' | grep -v hardware-configuration.nix)

# 静默检查音频链路状态，不播放声音
audio:
  systemctl --user is-active easyeffects
  wpctl status | grep -E 'ee_soe_|easyeffects_sink|DAC' || true

# 输入法 / 剪贴板 / XFCE 快捷键状态
desktop:
  fcitx5-remote -n || true
  xfconf-query -c xfce4-keyboard-shortcuts -p '/commands/custom/<Primary><Alt>t' || true
  xfconf-query -c xfce4-keyboard-shortcuts -p '/commands/custom/<Super>space' || true
  xfconf-query -c xfce4-panel -p '/plugins/clipman/settings/max-texts-in-history' || true
  ls -1 "$HOME"/.config/autostart/*clipman* 2>/dev/null || echo 'clipman autostart: 0'
  busctl --user list 2>/dev/null | grep org.xfce.clipman || true
  grep '^Exec=' "$HOME/.config/autostart/onboard-autostart.desktop" 2>/dev/null || true
  pgrep -af 'onboard' || true
