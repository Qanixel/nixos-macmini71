{
  lib,
  stdenv,
  fetchurl,
  unzip,
  autoPatchelfHook,
  makeWrapper,
  gtk3,
  pango,
  cairo,
  gdk-pixbuf,
  atk,
  glib,
  libepoxy,
  fontconfig,
  harfbuzz,
  alsa-lib,
  pipewire,
  libpulseaudio,
  zlib,
}:

# NaivG/bilimusic —— Flutter 桌面客户端。
#
# 这里**不构建上游源码**：直接取 release 里已经编译好的 linux-x64 zip
# （上游 README 说明解压即可运行），只用 autoPatchelfHook 把二进制的
# ELF 解释器和 RUNPATH 改写成 Nix store 里的路径。
# 因此升级版本只需改 version + url + hash 三处，不涉及 Dart/Flutter 工具链。
#
# 依赖来源：ldd 对 bundle/bilimusic 与 bundle/lib/libmpv.so 的实测缺库。
# libjvm.so 由 libdartjni.so 的条件依赖带入，运行时并不加载，忽略。

stdenv.mkDerivation (finalAttrs: {
  pname = "bilimusic";
  version = "1.12.0";

  src = fetchurl {
    url = "https://github.com/NaivG/bilimusic/releases/download/${finalAttrs.version}%2B356/bilimusic_linux-x64-${finalAttrs.version}.356.zip";
    hash = "sha256-78JfqBo/nY9EDawOVB030JaK0K8zd2gUaEJMB/jfBLg=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    unzip
    makeWrapper
  ];

  buildInputs = [
    gtk3
    pango
    cairo
    gdk-pixbuf
    atk
    glib
    libepoxy
    fontconfig
    harfbuzz
    alsa-lib
    pipewire
    libpulseaudio
    zlib
    stdenv.cc.cc.lib
  ];

  # libdartjni.so 里对 libjvm.so 的 DT_NEEDED 是可选路径，上游发行版同样不解析。
  autoPatchelfIgnoreMissingDeps = [ "libjvm.so" ];

  unpackPhase = ''
    runHook preUnpack
    unzip -q "$src"
    runHook postUnpack
  '';

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/opt/bilimusic" "$out/bin"
    cp -r build/linux/x64/release/bundle/. "$out/opt/bilimusic/"

    # 包内的 libsqlite3.so 是靠 Dart 的 dart:ffi 用裸文件名 dlopen 的
    # （"Failed to load dynamic library 'libsqlite3.so'"），autoPatchelf
    # 只改 DT_NEEDED 的 RUNPATH，管不到 dlopen，所以这里显式补上同目录。
    makeWrapper "$out/opt/bilimusic/bilimusic" "$out/bin/bilimusic" \
      --prefix LD_LIBRARY_PATH : "$out/opt/bilimusic/lib"
    runHook postInstall
  '';

  # Flutter 的 libapp.so 等已 strip 过，重复 strip 会破坏 AOT 段。
  dontStrip = true;

  meta = {
    description = "Bilibili 第三方桌面音乐播放器（Flutter，预编译发行版）";
    homepage = "https://github.com/NaivG/bilimusic";
    license = lib.licenses.agpl3Only;
    mainProgram = "bilimusic";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
