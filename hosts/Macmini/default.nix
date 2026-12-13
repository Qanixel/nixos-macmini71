{
  config,
  pkgs,
  lib,
  ...
}:

{
  imports = [
    ../../modules/hardware/mpfan.nix
    ../../modules/desktop/bilibili.nix
    ../../modules/desktop/bilimusic.nix
    ../../modules/services/timer.nix
    ../../modules/services/pipewire.nix
    ../../modules/services/flatpak.nix
    ../../modules/desktop/remote.nix
    ../../modules/system/server.nix
    ../../modules/system/debug.nix
    ../../modules/system/performance.nix
    ../../modules/desktop/desktop.nix
    ../../modules/desktop/ime.nix
    ../../modules/system/terminal.nix
  ];

  mirrors.enable = true;

  # ==================== 引导与系统基础 ====================
  boot = {
    loader = {
      systemd-boot.enable = true;
      systemd-boot.configurationLimit = 5;
      # 菜单停 3 秒：留出内核/Wi-Fi 出问题时按方向键选旧代次的窗口。
      # （曾设 1 秒，几乎来不及反应；代价只是多 2 秒启动时间。）
      timeout = 3;
      efi.canTouchEfiVariables = true;
    };

    # ==================== 硬件与驱动（Broadcom Wi-Fi） ====================
    kernelModules = [ "wl" ];
    extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
    blacklistedKernelModules = [
      "b43"
      "bcma"
      "brcmfmac"
      "brcmsmac"
      "ssb"
      "mac80211"
    ];
  };

  time.timeZone = "Asia/Shanghai";

  i18n.defaultLocale = "zh_CN.UTF-8";
  i18n.extraLocaleSettings = lib.genAttrs [
    "LC_ADDRESS"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_MONETARY"
    "LC_NAME"
    "LC_NUMERIC"
    "LC_PAPER"
    "LC_TELEPHONE"
    "LC_TIME"
  ] (_: "zh_CN.UTF-8");

  # ==================== 网络与主机名 ====================
  networking = {
    hostName = "Macmini";
    # NetworkManager 的 iwd 后端（比 wpa_supplicant 连接更快更稳）。
    # wifi.backend = "iwd" 已隐含 networking.wireless.iwd.enable = true（由
    # networkmanager.nix 设置），不再重复声明；iwd 包仍在系统里，iwctl 照常可用。
    networkmanager = {
      enable = true;
      wifi.backend = "iwd";
    };
  };

  hardware = {
    enableAllFirmware = true;
    cpu.intel.updateMicrocode = true;
  };

  nixpkgs.config = {
    allowUnfree = true;
    # broadcom-sta 被标记为 insecure，名称固定但版本号随内核升级变化。
    # 用谓词按包名放行，避免每次 nup 后手工追版本；其他 insecure 包仍会被拒绝。
    allowInsecurePredicate = pkg: lib.getName pkg == "broadcom-sta";
  };

  # ==================== 用户与软件包 ====================

  users.users.qanix = {
    isNormalUser = true;
    description = "Qanix";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    shell = pkgs.fish;
  };

  security.sudo.wheelNeedsPassword = false;

  programs = {
    firefox.enable = true;
    fish.enable = true;
    zsh.enable = true;
  };

  # UI 用 Noto Sans CJK，终端/编辑器用 Nerd Font。
  fonts.packages = with pkgs; [
    noto-fonts-cjk-sans
    nerd-fonts.jetbrains-mono
  ];

  # curl / less / which / gawk / gnused / gnutar / xz / zstd / util-linux 等
  # 已在 environment.corePackages，需要时直接用 command -v 确认，不要在这里重复列。
  environment.systemPackages = with pkgs; [
    vim-full
    git
    pciutils
    wget
  ];

  # ==================== 系统维护与 GC ====================

  # 控制日志占用，避免长期运行后 journal 无限增长。
  services.journald.settings.Journal = {
    SystemMaxUse = "500M";
    RuntimeMaxUse = "100M";
  };

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # store 里同一份构建产物会因路径不同而重复；auto-optimise 用硬链接去重。
      # 对 31 GiB 的 store 收益明显，代价是每次构建后多一次指纹扫描。
      auto-optimise-store = true;
    };
    gc = {
      automatic = true;
      # systemd 的 weekly 落在周一 00:00，而本机 21:45 关机、07:15 唤醒，
      # 那个时刻机器是关着的；Persistent=true 会在开机后补跑，时间不可控。
      # 显式定到唤醒之后的周一 07:30，让 GC 与作息对齐、时刻可预期。
      dates = "Mon 07:30";
      options = "--delete-older-than 7d";
    };
  };

  system.stateVersion = "26.05";
}
