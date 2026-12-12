# 仓库分层约定

新增文件前先读这里，避免又长出「什么都往 home/ 里塞」的熵。
目录树见 `AGENTS.md` §4，本文只讲**为什么这么分**。

## 分层规则

| 层 | 回答的问题 | 约束 |
| --- | --- | --- |
| `hosts/<host>/` | 这台机器是什么 | 只有一台机器，不做多 host 抽象 |
| `modules/{hardware,system,services,desktop}/` | 这台机器要不要它、装在哪一层 | 一个关注点一个文件 |
| `pkgs/<name>/` | 它怎么从上游产物变成 store 路径 | **不 import 任何模块**，用 `callPackage` 标准形参 |
| `home/` | 用户层怎么配 | 通过 `home/default.nix` 挂载 |
| `home/nvim/` | 编辑器的 Lua 配置 | nixCats 的 `luaPath`；构建前必须 `git add` |
| `assets/` | 需要入库的静态资源 | 目前只有壁纸，`home/theme.nix` 链接到用户目录 |
| `docs/` | 为什么要这样、怎么排查 | AGENTS.md 不承载长篇原理 |

挂载点只有两个：系统级 `hosts/Macmini/default.nix`，用户级 `home/default.nix`。
`hosts/Macmini/hardware-configuration.nix` 是 `nixos-generate-config` 产物，禁止手改。

## 三条取舍

**1. 打包逻辑与模块接线分离。**
`stdenv.mkDerivation` / `appimageTools` 直接写进模块，会让「改版本号」和「改系统配置」
挤在同一个文件里。现在 `pkgs/` 只管构建，模块里通常只有一行
`pkgs.callPackage ../../pkgs/<name> { }`。升版本只动 `pkgs/` 一个文件，
停用只注释模块里一行，`nix build .#<pkg>` 也能单独验证。

**2. 原理进 docs，结论留注释。**
一句话能说清的（这行为什么这么写）留在 `.nix` 注释里；
需要背景、方案对比、排查步骤的写进 `docs/`，`.nix` 只留一行指针。

**3. 不引入 `lib/` 和 `checks/`。**
只有一台机器，没有被两处以上复用的 helper，抽 `lib/` 只多一层跳转；
验证方式就是 `nev` + `nix build`，还不值得为它写 flake checks。
等出现第二台机器或第三处重复时再抽。

## 家目录侧（不在 Nix 管理内，仅供参考）

| 现状 | 说明 |
| --- | --- |
| `~/.cache` 约 0.5 G | 目前正常；`~/.cache/spotify` 的 8.9 G 已清理 |
| `~/bin/ninimenu` 76 M | 旧手工二进制，已归档/清理，长期需要就纳入 `pkgs/` |
| `~/OldDSnix` 2 M | 旧配置残留，已移入 `~/archived/` |
| `~/power-schedule.nix` | 已归档；有用的 RTC 机制在 `modules/services/timer.nix` |

这些是「用户数据摆放」，不是 Nix 配置结构问题，仓库无需为此改动。
