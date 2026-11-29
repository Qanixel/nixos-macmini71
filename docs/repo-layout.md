# 仓库目录结构说明与优化方案

本文记录 `nixos-macmini71` 的分层约定，以及一次结构梳理中做出的取舍。
新增文件前先读这里，避免又长出"什么都往 home/ 里塞"的熵。

## 当前分层

```
flake.nix                              # 唯一入口：inputs + nixosConfigurations.Macmini
hosts/<host>/default.nix               # 主机主体：引导、网络、用户、系统包、GC
hosts/<host>/hardware-configuration.nix# nixos-generate-config 产物，禁止手改
modules/hardware/                      # 与具体主板/芯片绑定（mpfan 风扇控制）
modules/system/                        # 与桌面无关的系统行为
  server.nix     OpenSSH / mosh
  debug.nix      nix-ld、linger
  performance.nix zram、sysctl、ananicy、观测工具
  sched.nix      sched_ext 实验开关（默认关）
  terminal.nix   kitty terminfo
modules/services/                      # 常驻服务
  pipewire.nix / flatpak.nix / timer.nix
modules/desktop/                       # 桌面会话内的东西
  desktop.nix    XFCE + lightdm
  remote.nix     uinput / KDE Connect / onboard
  bilibili.nix   官方 bilibili 客户端 + mpv/yt-dlp
  bilimusic.nix  两个第三方 B 站客户端（见下）
pkgs/                                  # ★ 新增：本仓库自己打包的软件
  bilimusic/default.nix           Flutter 预编译 zip + autoPatchelf
  bilimusic-electron/default.nix  AppImage + appimageTools.wrapType2
home/                                  # home-manager 用户层
  default.nix    imports + 身份 + stateVersion
  packages.nix   CLI/GUI 软件包
  programs.nix   git / starship / bun / lazygit / alacritty
  shell.nix      bash/zsh/fish/fzf/zoxide/zellij/direnv + 别名
  audio.nix      EasyEffects 响度归一化
  xfce.nix       DPMS 熄屏
  spotify.nix    spicetify 子模块
docs/                                  # ★ 新增：长文档（本目录）
  repo-layout.md      本文
  audio-loudness.md   音量忽大忽小的成因与方案
AGENTS.md                              # 面向接手的 Agent/维护者的操作手册
README.md / TODO.md
```

## 本次调整与理由

### 1. 新增 `pkgs/`，把"打包逻辑"从"模块接线"里剥出来

之前仓库里没有任何本地包。这次要装两个 nixpkgs 里没有的 B 站客户端，
如果把 `stdenv.mkDerivation` / `appimageTools.wrapType2` 直接写进
`modules/desktop/*.nix`，模块文件会变成几百行的打包脚本，改版本号和改系统配置
两种完全不同的操作挤在同一个文件里。

现在分工固定为：

- `pkgs/<name>/default.nix` —— 只回答"这个软件怎么从上游产物变成 store 路径"，
  用 `callPackage` 的常规形参签名（首行 `{ lib, stdenv, ... }`），不 import 任何模块。
- `modules/<类>/<name>.nix` —— 只回答"这台机器要不要装它、装在哪一层"，
  内容通常就是一行 `pkgs.callPackage ../../pkgs/<name> { }`。

好处：升级某个包只动 `pkgs/` 一个文件；想临时停用某个包只注释模块里的一行，
不影响打包定义；`nix build .#<pkg>` 之类的单包验证也更直观。

### 2. 新增 `docs/`，把"为什么"从代码注释里搬出来

`modules/desktop/bilibili.nix` 里已经有一大段"如何在 Haswell 上硬解"的说明，
这种内容放在 .nix 注释里会让文件难以扫读。约定：

- **能一句话说清的**（某行配置为什么这么写）→ 留在 .nix 注释里，就近可读。
- **需要背景、方案对比、排查步骤的**（音频响度、硬解、目录约定）→ 写进 `docs/`，
  .nix 里只留一行指针。
- `AGENTS.md` 仍是"操作手册"：命令、复核步骤、已知坑；它不承载长篇原理。

### 3. 保留 `hosts/<host>/` 单主机结构，不引入 `lib/`

只有一台机器，没有第二个 host、也没有被两处以上复用的自定义函数，
现在抽 `lib/` 只会多一层跳转。等出现第二台机器或第三处重复的 helper 时再抽。
同理，没有引入 `checks/`：本仓库的验证方式就是 `nix eval ... drvPath` +
`nix build`，还不值得为它写 flake checks。

### 4. 模块文件名与所在目录的对应关系保持"一个关注点一个文件"

`modules/desktop/bilibili.nix`（官方客户端）与 `modules/desktop/bilimusic.nix`
（两个第三方客户端）刻意分开：前者是 nixpkgs 现成包 + 解码策略说明，
后者是本仓库自打包 + 二进制来源说明，回滚时互不牵连。

## 家目录侧的结构问题（与仓库无关，但值得一并处理）

盘点 `/home/qanix` 时发现的、可以低成本改善的点（都不在 Nix 管理范围内，
要不要做由用户决定）：

| 现状 | 问题 | 建议 |
| --- | --- | --- |
| `~/.cache` 9.4 G，其中 `spotify` 8.9 G | 缓存无上限增长，挤占 136 G 根分区 | `rm -rf ~/.cache/spotify`（会重新下载），或给 spotify 单独设 cache 上限 |
| `~/bin/ninimenu` 76 M（可执行 + 同名 tar.gz 备份 + data/uploads） | 手工放置的二进制，升级/回滚全靠记忆 | 若要长期留，纳入 `pkgs/` 或至少把 tar.gz 移出 `~/bin` |
| `~/power-schedule.nix` 257 行在仓库外 | 仓库里无任何引用，容易失传 | 移到 `modules/system/power-schedule.nix` 并挂进 imports，或归档到 `docs/` |
| `~/.local/bin` 空目录 | 无害，但 PATH 里多一个空项 | 可保留（很多工具默认写这里） |
| `~/OldDSnix` 2.0 M | 旧配置残留 | 确认无用后删除或打包归档 |

仓库本身不需要为这些做任何改动——它们是"用户数据摆放"，不是 Nix 配置结构问题。
