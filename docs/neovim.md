# Neovim：nixCats-nvim

选 nixCats 的原因：**Nix 只负责装插件/LSP，配置仍是普通 Lua**，不需要为每个插件学一套
Nix 选项。代价是新增文件必须先进 Git，且 `home/nvim/` 的目录结构就是 Neovim 的 runtimepath。

> 上游 README 已标注维护模式，作者推荐后继 `nix-wrapper-modules#neovim`。当前仍按
> nixCats 使用，input 固定到锁文件中的修订；以后要迁移再单独评估。

## 文件

| 文件 | 作用 |
| --- | --- |
| `home/nvim.nix` | nixCats HM 模块：`categoryDefinitions` + `packageDefinitions` |
| `home/nvim/init.lua` | 普通 Neovim 配置：options、插件 setup、键位、LSP |
| `flake.nix` | `nixCats` input |
| `home/default.nix` | import `./nvim.nix` |

`settings.wrapRc = true`，不需要 `~/.config/nvim`；`EDITOR=nvim` 由 home-manager 写入。

## 加插件

1. 在 `home/nvim.nix` 的 `startupPlugins.general` 里加 `pkgs.vimPlugins.<name>`。
2. 在 `home/nvim/init.lua` 里 `require(...).setup()`。
3. `git add home/nvim.nix home/nvim`，否则 flake 看不到新 Lua 文件。
4. `just check` → `just build`。

需要懒加载时再引入 `lze`/`lz.n`，把插件移到 `optionalPlugins`，在 Lua 里 `packadd`；
当前插件量在 Haswell 上直接启动即可。

## 加 LSP

1. `home/nvim.nix` 的 `lspsAndRuntimeDeps.<lang>` 里加 server 包。
2. `home/nvim/init.lua` 的 `servers` 表里加同名 server（如 `rust_analyzer`）。
3. 插件/LSP 都来自 nixpkgs，不需要 Mason。

## 升级

```bash
nix flake update nixCats          # 只前移 nixCats；nixpkgs 一起前移时再 nix flake update
git add home/nvim flake.lock
just check && just build
```

nixCats 与 nixpkgs 的兼容性比 NixVim 宽松，但仍建议一起前移。升级后跑：

```bash
nvim --headless '+checkhealth' +qa
```

## 当前插件

Catppuccin、lualine、telescope、treesitter（all grammars）、blink.cmp、nvim-lspconfig、
gitsigns、which-key、oil、autopairs、indent-blankline、comment、vim-sleuth。
