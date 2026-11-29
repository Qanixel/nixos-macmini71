# ─────────────────────────────────────────────────────────────
#  B 站第三方音乐客户端：NaivG/bilimusic 与 HanversionOvO/BiliMusic
# ─────────────────────────────────────────────────────────────
#
# 两个项目在 nixpkgs 里都没有包，但上游都发布了**预编译**产物，
# 因此不需要构建：本仓库只做「取产物 + 改 ELF 路径 + 装进 store」。
#
#   pkgs/bilimusic/          Flutter，取 linux-x64 zip，用 autoPatchelfHook
#                            重写 ELF 解释器与 RUNPATH。
#   pkgs/bilimusic-electron/ Electron，取 AppImage，用 appimageTools.wrapType2
#                            解包并套 fhsenv 包装。
#
# 与 modules/desktop/bilibili.nix（官方 bilibili 客户端）互不影响，
# 二者可共存。升级方式：改对应 default.nix 里的 version + url + hash。
# ─────────────────────────────────────────────────────────────
{ pkgs, ... }:

{
  environment.systemPackages = [
    (pkgs.callPackage ../../pkgs/bilimusic { })
    (pkgs.callPackage ../../pkgs/bilimusic-electron { })
  ];
}
