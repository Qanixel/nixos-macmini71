# XFCE 外观、面板与 Flatpak

操作入口在 `home/theme.nix`（主题/字体/光标/壁纸）、`home/xfce.nix`（面板/快捷键/DPMS）
和 `modules/desktop/desktop.nix`（包与系统级默认值）。

## 主题组合

| 项 | 值 | 包 |
| --- | --- | --- |
| GTK / xfwm4 | `catppuccin-mocha-mauve-standard` | `catppuccin-gtk.override { variant="mocha"; accents=["mauve"]; }` |
| 图标 | `Papirus-Dark` | `papirus-icon-theme` |
| 光标 | `Bibata-Modern-Ice`，24 | `bibata-cursors` |
| UI 字体 | Noto Sans CJK SC 10 | `noto-fonts-cjk-sans` |
| 等宽字体 | JetBrainsMono Nerd Font 10 | `nerd-fonts.jetbrains-mono` |

同一套值同时写 GTK（`gtk.*`）和 XFCE（`xfconf.settings.xsettings` / `xfwm4`），
因为 XFCE 面板和 xfwm4 不读 GTK 的 `settings.ini`。DPI 保持 100，沿用原来手动设置。

## 面板

顶部单面板，36px，插件从左到右：

| plugin-id | 类型 | 说明 |
| --- | --- | --- |
| 10 | `whiskermenu` | 应用菜单，600×520，不显示按钮文字 |
| 11 | `docklike` | 现代任务栏 |
| 12 | `separator` | expand，推开左右 |
| 19 | `xfce4-clipman-plugin` | 剪贴板历史 |
| 20 | `screenshooter` | 截图 |
| 13 | `notification-plugin` | 通知历史 |
| 14 | `pulseaudio` | 音量，最大 100，关闭提示音 |
| 15 | `systray` | 托盘 |
| 21 | `cpugraph` | CPU 使用率曲线 |
| 16 | `clock` | 24h，日期 `%m-%d %a`，JetBrainsMono 11 |
| 17 | `actions` | 锁屏/注销/重启/关机（按钮式） |
| 18 | `showdesktop` | 显示桌面 |

位置字符串 `p=6;x=0;y=0` 是左上；想回到底部改成 `p=8;x=0;y=0`。
旧 plugin-1..9 仍留在 XML 里但不在 `plugin-ids`，不影响显示。

插件类型名就是 `panel/plugins/<name>.desktop` 的文件名：clipman 是
`xfce4-clipman-plugin`（不是 `clipman`），screenshooter 是 `screenshooter`。
actions 的 `items` 必须带 `+` 前缀（如 `+shutdown`），否则不会显示按钮。

`xfconf` 写入后由 `home.activation.xfcePanelReload` 执行 `xfce4-panel -r`。
手工重载：`xfce4-panel -r`；主题不刷新时 `xfsettingsd --replace` 或重新登录。

### Docklike

- 默认配置在 `/etc/xdg/xfce4/panel/docklike.rc`（`environment.etc` 生成）。
- 插件首次改设置后写 `~/.config/xfce4/panel/docklike-11.rc`，之后以用户文件优先；
  所以不要把这个 rc 做成 Nix 只读 symlink。
- 固定项默认 `firefox;bilibili;spotify;alacritty;`。**不要带 `.desktop` 后缀**：
  docklike 内部按去掉后缀的 id 匹配，带后缀会退化成齿轮图标。

## 壁纸

`assets/wallpapers/xiaohei-tv.png` 由 `home.file` 链到
`~/.local/share/wallpapers/xiaohei-tv.png`，`xfconf` 把 `monitorHDMI-2` 的
`last-image` 指向它，`image-style=5`（zoom）。换显示器/接口后要改键名。

## 合成器

继续用 XFCE 自带合成器（`xfwm4 /general/use_compositing = true`），不加 picom。
Haswell + 1080p 视频下 picom 容易引入撕裂/额外负载；需要圆角/模糊再单独评估。

## Flatpak

`nix-flatpak v0.8.0` 在 system activation 时收敛：

```nix
services.flatpak = {
  enable = true;
  packages = [ "com.github.KRTirtho.Spotube" "de.haeckerfelix.Shortwave" "io.freetubeapp.FreeTube" ];
  uninstallUnmanaged = true;
  update.auto = { enable = true; onCalendar = "weekly"; };
};
```

- **新应用必须写进 `modules/services/flatpak.nix`**；GUI 里临时装的会被清掉。
- 孤儿 runtime 用 `flatpak uninstall --unused` 清一次；nix-flatpak 不管 runtime。
- Flatpak 应用默认使用 runtime 自带 GTK 主题，和 host 的 Catppuccin 可能不一致；
  不默认强推 `GTK_THEME`，需要时再加 overrides。
