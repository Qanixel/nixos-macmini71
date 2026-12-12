{ pkgs, ... }:

let
  # 用 nixpkgs 的 fcitx5-rime，并把词典换成雾凇拼音（rime-ice）。
  # rime-ice 包不含 default.yaml；用户级 default.custom.yaml 在 home/ime.nix。
  rime = pkgs.fcitx5-rime.override {
    rimeDataPkgs = [ pkgs.rime-ice ];
  };
in
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5 = {
      addons = [ rime ];

      settings.inputMethod = {
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "rime";
        };
        "Groups/0/Items/0" = {
          Name = "keyboard-us";
        };
        "Groups/0/Items/1" = {
          Name = "rime";
        };
      };
    };
  };
}
