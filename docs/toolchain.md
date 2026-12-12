# bun、lazygit、shell 与 nix-ld

## bun（`home/programs.nix`）

nixpkgs 的 bun 用上游 `bun-linux-x64-baseline.zip`，**不编译**。baseline 面向老 CPU，
Haswell 正好适用（非 baseline 产物要求 AVX2，Haswell 桌面型号支持不完整）。

- `enableGitIntegration = false`：否则会往全局 git 配置写 `*.lockb` 的 binary diff + textconv。
  bun 1.2 起默认写文本 `bun.lock`，二进制锁文件已是历史，没必要污染全局配置。
- `settings.telemetry = false` 生成 `~/.config/.bunfig.toml`。

## lazygit

`gui.nerdFonts = true`：已安装 JetBrainsMono Nerd Font，图标不再出现豆腐块。
配置写 `~/.config/lazygit/config.yml`（仅当 `settings != {}` 时生成），别名 `lg`。
配 zellij 用：SSH 断线 `zellij attach` 回来，lazygit 交互状态还在。

## fish / zsh 分工

- **fish 是登录/交互 shell**（`users.users.qanix.shell = pkgs.fish`），插件
  `grc` / `fzf-fish` / `forgit` / `autopair`，提示符用 starship 的
  `catppuccin-powerline` 预设。
- **zsh 保留**：Agent 的 shell 工具在 `home/opencode.nix` 里固定为 zsh，脚本和
  `zsh -ic 'nev'` 也继续可用。不要因为 fish 成为默认 shell 就删除 zsh。
- 别名定义在 `home/shell.nix`，三种 shell 共享；`zellij` 的 `default_shell` 是 fish。

## nixCats 与 nix-flatpak

- Neovim 用 nixCats-nvim，结构见 `docs/neovim.md`；`home/nvim/` 下的 Lua 文件
  构建前必须 `git add`。
- Flatpak 用 nix-flatpak，应用列表在 `modules/services/flatpak.nix`；详见
  `docs/desktop.md`。

## nix-ld：已开启，且不需要为 bun/lazygit 改动

**结论**：保持 `programs.nix-ld.enable = true`（`modules/system/debug.nix`）。

| 疑问 | 事实 |
| --- | --- |
| bun/lazygit 需要它吗 | 不需要。nixpkgs 正常打包，ELF 解释器与 RUNPATH 已指向 store |
| 那它对本机有什么用 | 跑**非 nixpkgs 的预编译二进制**：VS Code Remote-SSH 服务端、`~/.vscode-server` 里的扩展工具、npm/pip 带原生模块的产物 |
| 关掉会怎样 | 这些会报 `no such file or directory`（缺 `/lib64/ld-linux-x86-64.so.2`） |
| 打开有代价吗 | 只是一个符号链接 + 少量默认库，无守护进程、无性能开销 |

默认只带 `zlib`、`libstdc++`、`curl`、`openssl`、`attr`，够纯命令行，不够 GUI。

**反模式**：缺库时优先像 `pkgs/bilimusic` 那样单独打包（autoPatchelf 精确改 RUNPATH + wrapper），
而不是把 GTK/Qt 整套倒进全局 `nix-ld.libraries`——那会让每个进程继承一大串库路径，
扩大攻击面还容易版本冲突。nix-ld 只适合零散的、临时性的、不值得打包的二进制。

**踩过的坑**：Flutter 的 `libsqlite3.so` 是 Dart 通过 `dart:ffi` 用**裸文件名 dlopen** 的
（`Failed to load dynamic library libsqlite3.so`）。`autoPatchelfHook` 只改 `DT_NEEDED`
对应的 RUNPATH，管不到 dlopen，所以 `pkgs/bilimusic/default.nix` 额外用 `makeWrapper`
加了 `--prefix LD_LIBRARY_PATH : $out/opt/bilimusic/lib`。
