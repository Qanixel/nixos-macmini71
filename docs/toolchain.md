# bun、lazygit 与 nix-ld

本文记录本次为 Macmini 增加的两件开发工具，以及"要不要为此打开 nix-ld"的判断过程。

## 1. bun

`home/programs.nix`：

```nix
programs.bun = {
  enable = true;
  enableGitIntegration = false;
  settings.telemetry = false;
};
```

- **不编译**：nixpkgs 的 `bun`（本机 1.4.4）用的是上游预编译产物
  `bun-linux-x64-baseline.zip`。baseline 面向老 CPU，Haswell 正好适用
  （非 baseline 产物要求 AVX2，Haswell 桌面型号支持不完整，baseline 更保险）。
- `enableGitIntegration = false`：home-manager 打开这个选项会往 git 配置里写
  `*.lockb binary diff=lockb` + textconv。bun 1.2 起默认写**文本** `bun.lock`，
  二进制锁文件已是历史，没必要污染全局 git 配置。
- `settings.telemetry = false` 会生成 `~/.config/.bunfig.toml`。
- 常用：`bun run` / `bun install` / `bun x`；`bun test` 与 Node 的 `node:test` 兼容。

## 2. lazygit

```nix
programs.lazygit = {
  enable = true;
  settings = {
    gui.nerdFonts = false;
    gui.language = "zh-CN";
    gui.theme.lightTheme = false;
    git.paging.colorArg = "always";
  };
};
```

- `nerdFonts = false`：本机没有装 Nerd Font，关掉后 lazygit 用 ASCII 图标，
  不会出现一片"豆腐块"。
- 配置写到 `~/.config/lazygit/config.yml`；home-manager 只在 `settings != {}` 时生成该文件。
- home-manager 同时注册 `lg` 别名（bash/zsh/fish 生效）。
- 和 `zellij` 搭配：SSH 断线后 `zellij attach` 回来，lazygit 的交互状态还在。

## 3. nix-ld：需不需要打开？

**结论：保持已打开（`modules/system/debug.nix` 里本来就是 `true`），不需要为 bun/lazygit 做任何改动。**

| 疑问 | 事实 |
| --- | --- |
| bun/lazygit 需要 nix-ld 吗？ | **不需要**。两者都是 nixpkgs 正常打包的程序，ELF 解释器与 RUNPATH 已指向 store 路径，直接可执行。 |
| 那 nix-ld 对本机还有什么用？ | 运行**非 nixpkgs 的预编译二进制**：VS Code Remote-SSH 服务端、`~/.vscode-server` 里的扩展工具、npm/pip 下载的带原生模块的产物、手工放置的 release 二进制。 |
| 关掉会怎样？ | 上述预编译二进制会报 `no such file or directory`（缺 `/lib64/ld-linux-x86-64.so.2`）。本机的 VS Code 远程开发流程依赖它。 |
| 打开有代价吗？ | 只是一个 `/lib64/ld-linux-x86-64.so.2` 符号链接 + 少量默认库，无守护进程、无性能开销。 |

nix-ld 默认提供的库（nixpkgs `nixos/modules/programs/nix-ld.nix`）是
`zlib`、`stdenv.cc.cc`（libstdc++）、`curl`、`openssl`、`attr`，只够"纯命令行工具"。
GUI 类二进制（依赖 GTK/Qt/GL）不在其中。

**什么时候需要往 `programs.nix-ld.libraries` 里加东西**：某个预编译程序报缺
`libgtk-3.so.0`、`libnss3.so`、`libgbm.so.1` 之类的库时。做法：

```nix
programs.nix-ld.libraries = with pkgs; [
  gtk3
  nss
  libgbm
  alsa-lib
];
```

但这里有一个**反模式**要提醒：如果缺库的是"某个具体软件的发行版二进制"，
优先像本仓库 `pkgs/bilimusic` 那样单独打包（autoPatchelf 精确改 RUNPATH 并加 wrapper），
而不是把所有 GUI 库倒进全局 nix-ld——后者让每个用户、每个进程都继承一大串库路径，
既扩大攻击面，也容易引入版本冲突。nix-ld 适合"零散的、临时的、不值得打包的"二进制。

顺带记一个本次踩到的坑：Flutter 应用的 `libsqlite3.so` 是 Dart 通过 `dart:ffi`
用**裸文件名 dlopen** 的（报错原文 `Failed to load dynamic library libsqlite3.so`），
`autoPatchelfHook` 只改 `DT_NEEDED` 对应的 RUNPATH，管不到 dlopen，
所以 `pkgs/bilimusic/default.nix` 里额外用 `makeWrapper` 加了
`--prefix LD_LIBRARY_PATH : $out/opt/bilimusic/lib`。