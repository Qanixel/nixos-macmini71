{ pkgs, ... }:

{
  # fcitx5 + 拼音。默认组里保留 keyboard-us 和 pinyin，
  # 首次登录即有中文输入；用户之后在 GUI 里的配置写到 ~/.config/fcitx5，
  # 会优先于这里生成的 /etc/xdg/fcitx5/profile。
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5 = {
      addons = [ pkgs.qt6Packages.fcitx5-chinese-addons ];

      settings.inputMethod = {
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "pinyin";
        };
        "Groups/0/Items/0" = {
          Name = "keyboard-us";
        };
        "Groups/0/Items/1" = {
          Name = "pinyin";
        };
      };
    };
  };
}
