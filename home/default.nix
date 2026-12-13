{ inputs, ... }:

{
  imports = [
    ./packages.nix
    ./programs.nix
    ./shell.nix
    ./spotify.nix
    ./xfce.nix
    ./theme.nix
    ./ime.nix
    ./onboard.nix
    ./audio.nix
    ./xdg.nix
    ./nvim.nix
    ./opencode.nix
    inputs.nix-index-database.homeModules.nix-index
  ];

  home = {
    username = "qanix";
    homeDirectory = "/home/qanix";

    # 控制 Home Manager 的状态迁移假设；不要随 NixOS 版本号顺手改。
    stateVersion = "26.05";
  };
}
