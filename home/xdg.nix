{ ... }:

{
  # 桌面/开始菜单里的 bilibili 入口。
  #
  # 为什么需要覆盖：nixpkgs 自带的 entry 里写的是**绝对 store 路径**
  #   Exec=/nix/store/xxxx-bilibili-1.19.0-3/bin/bilibili %u
  # 一旦升级 bilibili，旧 store 路径被 GC 删除，桌面上的拷贝就成了死链接
  # （点击无反应，也不报错）。这里改用 PATH 里的 bilibili，随版本自动跟随。
  xdg.desktopEntries.bilibili = {
    name = "哔哩哔哩";
    genericName = "Bilibili 桌面客户端";
    comment = "哔哩哔哩桌面版";
    exec = "bilibili %u";
    icon = "io.github.msojocs.bilibili";
    terminal = false;
    categories = [
      "AudioVideo"
      "Video"
    ];
    settings.StartupWMClass = "bilibili";
  };
}
