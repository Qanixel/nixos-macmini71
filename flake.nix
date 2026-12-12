{
  description = "Qanix's Nixos configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # nixos-unstable 对应 home-manager 的 master 分支；
    # follows 让 home-manager 复用同一份 nixpkgs，避免两份依赖。
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mirrors-nix.url = "github:luochen1990/mirrors-nix";

    spicetify-nix.url = "github:Gerg-L/spicetify-nix";
    spicetify-nix.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    # Flatpak 声明式管理：安装/卸载/更新由系统 activation 收敛。
    # 固定稳定 tag，避免 main 分支的早期变更。
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.8.0";

    # Neovim：用 Nix 装插件与 LSP，配置仍写在 Lua。
    # 上游明确建议不要给 nixCats 加 nixpkgs.follows。
    nixCats.url = "github:BirdeeHub/nixCats-nvim";
  };

  # 注意：inputs 里新增的依赖，需要在下面 outputs 的参数里继承（inputs@ 已包含全部）。

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      mirrors-nix,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      # 自打包软件单独可构建：nix build .#bilimusic / .#bilimusic-electron
      packages.${system} = {
        bilimusic = pkgs.callPackage ./pkgs/bilimusic { };
        bilimusic-electron = pkgs.callPackage ./pkgs/bilimusic-electron { };
      };

      formatter.${system} = pkgs.nixfmt;

      nixosConfigurations = {
        Macmini = nixpkgs.lib.nixosSystem {
          system = system;
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/Macmini/hardware-configuration.nix
            ./hosts/Macmini/default.nix
            mirrors-nix.nixosModules.default
            inputs.nix-flatpak.nixosModules.nix-flatpak
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.users.qanix = ./home/default.nix;
              home-manager.backupFileExtension = "backup";
            }
          ];
        };
      };
    };
}
