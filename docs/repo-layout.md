# 仓库分层约定

新增文件前先读这里，避免又长出「什么都往 home/ 里塞」的熵。
目录树见 `AGENTS.md` §3，本文只讲**为什么这么分**。

## 分层规则

| 层 | 回答的问题 | 约束 |
| --- | --- | --- |
| `hosts/<host>/` | 这台机器是什么 | 只有一台机器，不做多 host 抽象 |
| `modules/{hardware,system,services,desktop}/` | 这台机器要不要它、装在哪一层 | 一个关注点一个文件 |
| `pkgs/<name>/` | 它怎么从上游产物变成 store 路径 | **不 import 任何模块**，用 `callPackage` 标准形参 |
| `home/` | 用户层怎么配 | 通过 `home/default.nix` 挂载 |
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

| 现状 | 问题 | 建议 |
| --- | --- | --- |
| `~/.cache/spotify` 8.9 G | 缓存无上限，挤占根分区 | 删除（会重新下载）或单独设上限 |
| `~/bin/ninimenu` 76 M | 手工放置的二进制，升级靠记忆 | 长期留就纳入 `pkgs/` |
| `~/power-schedule.nix` 257 行在仓库外 | 仓库无引用，容易失传 | 移进 `modules/system/` 或归档 |
| `~/OldDSnix` 2.0 M | 旧配置残留 | 确认无用后删除 |

这些是「用户数据摆放」，不是 Nix 配置结构问题，仓库无需为此改动。
