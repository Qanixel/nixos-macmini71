# nixos-macmini71

Mac Mini 7,1（Late 2014，Haswell）上的 NixOS 配置，nixos-unstable + home-manager。

- 主机名：`Macmini`，局域网地址 `192.168.1.132`
- 重建：`sudo nixos-rebuild switch --flake .#Macmini`（由机器上的用户执行）
- 远程连接、调试工具、模块地图与回滚流程：见 [AGENTS.md](./AGENTS.md)

## 快速开始

```bash
ssh Macmini                     # 公钥登录（密码可作后备）
cd /home/qanix/nixos-macmini71
nix eval --raw .#nixosConfigurations.Macmini.config.system.build.toplevel.drvPath
```

## 目录

```
hosts/Macmini/     主机主体（引导、网络、用户、系统包、GC）
modules/           系统层模块：hardware / system / services / desktop
pkgs/              本仓库自己打包的软件（nixpkgs 没有的）
home/              home-manager 用户层（软件包、shell、桌面、音频）
docs/              长文档：目录约定、音频响度方案
```

## 文档分工

| 文件 | 内容 |
| --- | --- |
| [AGENTS.md](./AGENTS.md) | **操作手册**：连接、改→求值→重建→复核、别名、已知坑、回滚。接手先读这个 |
| [docs/audio-loudness.md](./docs/audio-loudness.md) | 响度问题的成因、实测数据与调参顺序 |
| [docs/repo-layout.md](./docs/repo-layout.md) | 目录分层约定与取舍理由 |
| [docs/toolchain.md](./docs/toolchain.md) | bun / lazygit / nix-ld 的取舍 |

原则：AGENTS.md 只写「不知道就会出错」的事，原理与数据放 `docs/`，不重复。

## 本仓库额外带的软件

| 软件 | 来源 | 方式 |
| --- | --- | --- |
| `bilimusic` | [NaivG/bilimusic](https://github.com/NaivG/bilimusic) | 取上游 Flutter linux-x64 zip，`autoPatchelfHook` 重写 ELF（不编译） |
| `bilimusic-electron` | [HanversionOvO/BiliMusic](https://github.com/HanversionOvO/BiliMusic) | 取上游 AppImage，`appimageTools.wrapType2` 包装（不编译） |
| `bun` / `lazygit` | nixpkgs | `programs.bun` / `programs.lazygit`（home-manager） |

升级自打包软件：改对应 `pkgs/<name>/default.nix` 的 `version`、`url`、`hash`
（`nix store prefetch-file --json <url>` 取新 hash）。
