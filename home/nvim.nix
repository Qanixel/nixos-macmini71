{ inputs, ... }:

let
  utils = inputs.nixCats.utils;
in
{
  imports = [ inputs.nixCats.homeModule ];

  # nixCats：Nix 负责装插件/LSP，Neovim 仍按普通 Lua 配置。
  # 配置目录在 ./nvim，新增文件后必须先 git add，否则 flake 看不到。
  nixCats = {
    enable = true;
    packageNames = [ "nvim" ];
    luaPath = ./nvim;
    addOverlays = [ (utils.standardPluginOverlay inputs) ];

    categoryDefinitions.replace =
      { pkgs, ... }:
      {
        lspsAndRuntimeDeps = {
          general = with pkgs; [
            ripgrep
            fd
            lazygit
          ];
          nix = with pkgs; [
            nixd
            alejandra
          ];
          lua = with pkgs; [
            lua-language-server
            stylua
          ];
          bash = with pkgs; [
            bash-language-server
            shellcheck
          ];
        };

        startupPlugins.general = with pkgs.vimPlugins; [
          catppuccin-nvim
          lualine-nvim
          vim-sleuth
          plenary-nvim
          telescope-nvim
          nvim-treesitter.withAllGrammars
          blink-cmp
          nvim-lspconfig
          gitsigns-nvim
          which-key-nvim
          oil-nvim
          nvim-autopairs
          indent-blankline-nvim
          comment-nvim
        ];
      };

    packageDefinitions.replace.nvim =
      { ... }:
      {
        settings = {
          wrapRc = true;
          suffix-path = true;
          suffix-LD = true;
          # 不抢系统 vim；需要时直接用 nvim。
          aliases = [ ];
        };
        categories = {
          general = true;
          nix = true;
          lua = true;
          bash = true;
        };
      };
  };

  home.sessionVariables.EDITOR = "nvim";
}
