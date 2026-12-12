---
name: nixos-package
description: 更新或验证 pkgs/ 下的自打包软件（bilimusic / bilimusic-electron）时使用；包含 version/url/hash 与单独构建方法。
---

# 自打包软件

- `pkgs/<name>/default.nix` 只负责从上游产物变成 store 路径；不 import 任何模块。
- 升级：改 `version`、`url`，再用 `nix store prefetch-file --json <url>` 取新 hash。
- 单独构建：`nix build --no-link .#bilimusic` 或 `.#bilimusic-electron`（flake 的 `packages` 输出）。
- Flutter 通过裸文件名 dlopen `libsqlite3.so`，wrapper 里必须保留 `LD_LIBRARY_PATH`（见 `pkgs/bilimusic/default.nix`）。
- 改完至少跑 `nix build --no-link .#<pkg>`；涉及系统接线时再跑 `just check`。
