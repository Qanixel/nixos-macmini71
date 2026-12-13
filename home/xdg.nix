_:

{
  # 启用 XDG 用户数据目录；桌面入口由下面的 xdg.desktopEntries 生成，
  # 经 home.packages（hiPrio）注入用户 profile，覆盖上游同名条目。
  xdg.enable = true;

  # 键名是 mimeType（不是 mimeTypes）；非标准字段走 settings.*。
  # terminal 的 default 就是 false（不渲染 Terminal= 行），不写；startupNotify
  # 的 default 是 null，显式 false 才会写出 StartupNotify=false。
  xdg.desktopEntries = {
    bilibili = {
      name = "哔哩哔哩";
      genericName = "Bilibili 桌面客户端";
      comment = "哔哩哔哩桌面版";
      exec = "bilibili %u";
      icon = "io.github.msojocs.bilibili";
      categories = [
        "AudioVideo"
        "Video"
      ];
      settings.StartupWMClass = "bilibili";
    };

    spotify = {
      name = "Spotify";
      genericName = "音乐播放器";
      comment = "Spotify 桌面客户端";
      exec = "spotify %U";
      icon = "spotify-client";
      # 必须含 AudioVideo，否则 desktop-file-validate 报「需要再含 AudioVideo」。
      categories = [
        "Audio"
        "Music"
        "Player"
        "AudioVideo"
      ];
      mimeType = [ "x-scheme-handler/spotify" ];
      settings.StartupWMClass = "spotify";
    };

    onboard-toggle = {
      name = "Onboard 屏幕键盘";
      comment = "显示或隐藏屏幕键盘";
      exec = "onboard-toggle";
      icon = "onboard";
      categories = [ "Utility" ];
      startupNotify = false;
    };
  };
}
