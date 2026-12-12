{
  lib,
  pkgs,
  appimageTools,
  fetchurl,
}:

# HanversionOvO/BiliMusic —— Electron 客户端。
#
# 上游只发行 AppImage，没有 nixpkgs 包。用 appimageTools.wrapType2
# 把 AppImage 的 squashfs 解出来，复用 appimageTools 自带的 fhsenv 提供
# Electron 需要的 GTK/NSS/字体等运行时，再生成一个可执行包装脚本。
# 全过程不编译任何源码，只做解包 + 包装。

appimageTools.wrapType2 {
  pname = "bilimusic-electron";
  version = "1.0.2";

  src = fetchurl {
    url = "https://github.com/HanversionOvO/BiliMusic/releases/download/v1.0.2/BiliMusic-1.0.2-x86_64.AppImage";
    hash = "sha256-qsR+zzIFfabQi7kPmDM6VlyTFmJLaddVoLjD9FHNe24=";
  };

  # keytar 之类的原生模块需要 libsecret。
  extraPkgs = _: [ pkgs.libsecret ];

  # AppImage 里的 chrome-sandbox 需要 setuid root，Nix store 给不了；
  # 关掉 Chromium 沙箱是 Electron on NixOS 的标准做法。
  extraArgs = [ "--no-sandbox" ];

  meta = {
    description = "Bilibili 第三方桌面客户端（Electron，AppImage 包装）";
    homepage = "https://github.com/HanversionOvO/BiliMusic";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
