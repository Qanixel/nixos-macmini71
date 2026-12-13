# XFCE 外观、面板、输入法与 Flatpak

入口：`home/theme.nix`（GTK/图标/光标/字体/壁纸）、`home/xfce.nix`（面板/快捷键/DPMS/Clipman）、
`home/onboard.nix`（Onboard 键盘与面板切换）、`modules/desktop/ime.nix`（fcitx5 + rime-ice 系统默认组）、
`home/ime.nix`（Rime 用户补丁与旧 profile 迁移）。

使用场景：厨房媒体影音电视，大部分时间只用鼠标；面板入口和 Onboard 都按鼠标优先设计。

## 主题

GTK 用 `catppuccin-mocha-mauve-standard`（`catppuccin-gtk.override`），图标 `Papirus-Dark`，
光标 `Bibata-Modern-Ice` 24，字体 Noto Sans CJK SC 10、标题 Bold 12。

**xfwm4 用 `Default`，不要指回 Catppuccin。** 当前 `catppuccin-gtk` 的 `xfwm4/` 只有
`themerc`、没有边框 PNG，指过去会“窗口装饰完全消失”。GTK 仍用 Catppuccin；xfwm4 不读
GTK 的 `settings.ini`，所以 `xsettings` 和 `xfwm4` 要分别写。DPI 保持 100。

## 面板

底部单面板 56px，图标自动（`icon-size=0`）、边框 0。插件顺序：
whiskermenu → docklike → separator → systray → notification → clipman → pulseaudio →
screenshooter → showdesktop → Onboard launcher → clock。

- Whisker：720×600，启动器 64px、分类 48px；时钟 JetBrainsMono 14。
- 位置 `p=8;x=960;y=1051` 是底部居中；插件类型名是
  `share/xfce4/panel/plugins/<name>.desktop` 的文件名，clipman 是 `xfce4-clipman-plugin`。
- `xfconf` 写入后由 activation 执行 `xfce4-panel -r`；手工重载同命令，主题不刷新时
  `xfsettingsd --replace` 或重新登录。

### Onboard

- 包在 `modules/desktop/remote.nix`，用户配置在 `home/onboard.nix`。
- dconf：`start-minimized=false`、`show-status-icon=false`、窗口 700×205、位置 `1175,754`、
  `force-to-top=true`、`docking-enabled=false`（包内 override 把它设成 true，必须显式覆盖）；
  登录后键盘显示，面板按钮可隐藏。
- 用户 autostart 覆盖包自带的 `onboard-autostart.desktop`，命令为 `onboard --startup-delay=3.0`。
- 面板 launcher（plugin 22）运行 `onboard-toggle`，走 Onboard 自己的 D-Bus 接口：
  `org.onboard.Onboard` / `/org/onboard/Onboard/Keyboard` 的 `ToggleVisible()`。
  可见性以只读属性 `Visible` 为准，不再依赖窗口几何，也不会拉起 10×10/20×20 辅助窗口。
  查询：`gdbus call --session --dest org.onboard.Onboard --object-path /org/onboard/Onboard/Keyboard
  --method org.freedesktop.DBus.Properties.Get org.onboard.Onboard.Keyboard Visible`。

### Clipman

面板 clipman 插件自己持有 `org.xfce.clipman`，这是唯一的剪贴板管理器实例。系统 autostart
是 `Hidden=true`；**不要保留用户 autostart**，否则会和插件同时启动并弹“已经运行”。
`home/xfce.nix` 的 activation 会删除 `xfce4-clipman.desktop` 和
`xfce4-clipman-plugin-autostart.desktop`；登录后 `ls ~/.config/autostart/*clipman*` 应为空。

### Docklike

默认配置在 `/etc/xdg/xfce4/panel/docklike.rc`；插件改设置后写
`~/.config/xfce4/panel/docklike-11.rc`，之后以用户文件优先，不要做成只读 symlink。
固定项用去后缀 id（`firefox;bilibili;...`），带 `.desktop` 会退化成齿轮图标。

## 输入法

fcitx5 + Rime，方案是雾凇拼音（rime-ice）。

- 包：`fcitx5-rime.override { rimeDataPkgs = [ pkgs.rime-ice ]; }`。
- 系统默认组：`keyboard-us` + `rime`，`DefaultIM=rime`。
- 用户补丁：`~/.local/share/fcitx5/rime/default.custom.yaml`，include `rime_ice_suggestion`，
  只保留 `rime_ice` 方案，候选 7 个。
- 旧 `~/.config/fcitx5/profile` 若仍是 `DefaultIM=pinyin`，activation 只迁移一次：
  备份为 `profile.before-rime`，并写 `.rime-migrated` 标记；之后 GUI 改回别的方案不会被反复覆盖。
  若 fcitx5 正在运行，activation 会再执行 `fcitx5-remote -r`，避免退出时把旧 pinyin 写回。

常用命令：`fcitx5-remote -n` 看当前方案，`fcitx5-remote -s rime` 切换，
`fcitx5-remote -r` 重载配置，`fcitx5-diagnose` 查 addon/环境变量。
切换后旧 fcitx5 进程不会自动重启；若有焦点窗口时 `fcitx5-remote -n` 仍不是 `rime`，重新登录一次。

## 壁纸、合成器与 Flatpak

壁纸 `assets/wallpapers/xiaohei-tv.png` 链到 `~/.local/share/wallpapers/`，
`xfconf` 把 `monitorHDMI-2` 的 `last-image` 指向它，`image-style=5`（zoom）；换接口要改键名。

合成器用 XFCE 自带，不加 picom：Haswell + 1080p 下 picom 容易撕裂/增加负载。
`use_compositing` 由 xfwm4 自己在首次启动时写入 `~/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml`
（实测为 `true`），**不在 Nix 里声明**；要复核用 `xfconf-query -c xfwm4 -p /general/use_compositing`。

Flatpak 应用写在 `modules/services/flatpak.nix`，由 `nix-flatpak` 在 activation 收敛；
`uninstallUnmanaged = true` 会清掉 GUI 里临时安装的应用。新应用改 Nix，不是 `flatpak install`。
