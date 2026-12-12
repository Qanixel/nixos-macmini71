{ ... }:

{
  # 启用 XDG 用户数据目录；桌面入口写到 ~/.local/share/applications，
  # docklike / whiskermenu 都能稳定找到。
  xdg.enable = true;

  # 不用 xdg.desktopEntries：当前 home-manager 与 nixpkgs 的
  # makeDesktopItem 在 extraConfig 上不兼容（HM 仍传，nixpkgs 已移除）。
  # 直接用 xdg.dataFile 写标准 .desktop 文本，稳定且可读。
  xdg.dataFile."applications/bilibili.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=哔哩哔哩
    GenericName=Bilibili 桌面客户端
    Comment=哔哩哔哩桌面版
    Exec=bilibili %u
    Icon=io.github.msojocs.bilibili
    Terminal=false
    Categories=AudioVideo;Video;
    StartupWMClass=bilibili
  '';

  xdg.dataFile."applications/spotify.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Spotify
    GenericName=音乐播放器
    Comment=Spotify 桌面客户端
    Exec=spotify %U
    Icon=spotify-client
    Terminal=false
    Categories=Audio;Music;Player;
    MimeType=x-scheme-handler/spotify;
    StartupWMClass=spotify
  '';
}
