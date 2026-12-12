# nixos-macmini71

Mac Mini 7,1（Late 2014，Haswell）上的 NixOS 配置，nixos-unstable + home-manager。

- 主机名：`Macmini`，局域网地址 `192.168.1.132`
- 登录/交互 shell：fish；zsh 保留给脚本和 Agent
- 桌面：XFCE + Catppuccin Mocha / Papirus / Docklike；输入法 fcitx5 + Rime 雾凇拼音
- 使用场景：厨房媒体影音电视，大部分时间鼠标操作；Onboard 屏幕键盘辅助
- 编辑器：nixCats-nvim（Nix 装插件与 LSP，Lua 写配置）
- Flatpak：nix-flatpak 声明式管理
- 重建：`sudo nixos-rebuild switch --flake .#Macmini`（由机器上的用户执行）
- 操作手册与回滚：见 [AGENTS.md](./AGENTS.md)

## 快速开始

```bash
ssh Macmini
cd /home/qanix/nixos-macmini71
just check                      # 语法 + 求值
just build                      # 真构建（慢，避开 21:45）
```

自打包软件可单独构建：`nix build .#bilimusic`、`nix build .#bilimusic-electron`。
格式化：`nix fmt` 或 `just fmt`。

## 目录

```
hosts/Macmini/     主机主体（引导、网络、用户、系统包、GC）
modules/           系统层模块：hardware / system / services / desktop
pkgs/              本仓库自己打包的软件（nixpkgs 没有的）
home/              home-manager 用户层（软件包、shell、桌面、音频、编辑器）
home/nvim/         nixCats 的 Lua 配置
assets/wallpapers/ 壁纸原图
docs/              原理、实测数据与调参顺序
```

## 文档分工

| 文件 | 内容 |
| --- | --- |
| [AGENTS.md](./AGENTS.md) | **操作手册**：工作约定、连接、改→求值→重建→复核、别名、已知坑、回滚 |
| [docs/audio-loudness.md](./docs/audio-loudness.md) | 响度问题的成因、实测数据与调参顺序 |
| [docs/repo-layout.md](./docs/repo-layout.md) | 目录分层约定与取舍理由 |
| [docs/toolchain.md](./docs/toolchain.md) | bun / lazygit / fish / nix-ld 的取舍 |
| [docs/desktop.md](./docs/desktop.md) | XFCE 主题、面板、Rime 输入法、壁纸与 Flatpak |
| [docs/neovim.md](./docs/neovim.md) | nixCats-nvim 结构、加插件/LSP、升级 |

原则：AGENTS.md 只写「不知道就会出错」的事，原理与数据放 `docs/`，不重复。

## 本仓库额外带的软件

| 软件 | 来源 | 方式 |
| --- | --- | --- |
| `bilimusic` | [NaivG/bilimusic](https://github.com/NaivG/bilimusic) | 取上游 Flutter linux-x64 zip，`autoPatchelfHook` 重写 ELF（不编译） |
| `bilimusic-electron` | [HanversionOvO/BiliMusic](https://github.com/HanversionOvO/BiliMusic) | 取上游 AppImage，`appimageTools.wrapType2` 包装（不编译） |
| `bun` / `lazygit` | nixpkgs | `programs.bun` / `programs.lazygit`（home-manager） |
| `nvim` | [nixCats-nvim](https://github.com/BirdeeHub/nixCats-nvim) | Nix 装插件/LSP，Lua 配置在 `home/nvim/` |
| Flatpak | [nix-flatpak](https://github.com/gmodena/nix-flatpak) | `services.flatpak.packages` 声明，activation 收敛 |

升级自打包软件：改对应 `pkgs/<name>/default.nix` 的 `version`、`url`、`hash`
（`nix store prefetch-file --json <url>` 取新 hash），再用 `nix build .#<name>` 单独验证。
