{ pkgs, ... }:

let
  # CachyOS 的 ananicy 规则会把 sshd/sshd-session nice 到 16；这是远程管理机，
  # 必须把 Networking/ssh.rules 过滤掉，其余应用优先级规则保留。
  ananicyRules = pkgs.runCommand "ananicy-rules-cachyos-no-ssh" { } ''
    mkdir -p $out/etc/ananicy.d
    cp -r ${pkgs.ananicy-rules-cachyos}/etc/ananicy.d/* $out/etc/ananicy.d/
    chmod -R u+w $out
    rm -f $out/etc/ananicy.d/00-default/Networking/ssh.rules
  '';
in
{
  # 16 GiB 内存取 25%（约 3.8 GiB）做 zstd 压缩交换，缓冲 Electron/Firefox/构建的内存峰值。
  # 这不是把 SSD 当 swap：zram 完全在内存里，延迟低，也不会增加磁盘写入。
  # CachyOS 默认 zram-size=ram（100%），本机 16 GiB/4 线程不需要那么激进；不够再调到 50。
  zramSwap = {
    enable = true;
    memoryPercent = 25;
    algorithm = "zstd";
    # 模块默认是 5。本机只有 zram0 一个 swap 设备，但显式保持高位能保证
    # 以后若加了磁盘 swap，匿名页仍然优先落进 zram。运行态复核：swapon --show PRIO=100。
    priority = 100;
  };

  # 面向 zram 的常见调优：优先把匿名页换到 zram，减少一次换页的簇大小，保留 inode/dentry 缓存。
  # dirty 比例对齐 CachyOS 的 10/3，降低突发写入时的回写抖动；构建吞吐异常时改回 20/10。
  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.page-cluster" = 0;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 3;
  };

  # 应用优先级调度：Firefox/终端等交互进程降 nice，nix 构建让出 CPU；sshd 保持默认。
  # 若出现异常，先 `sudo systemctl stop ananicy-cpp`，再决定是否关闭本段。
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = ananicyRules;
  };

  # 注：本机 Apple SSD 的 AHCI 控制器对 link_power_management_policy 的所有非
  # max_performance 写入都返回 EOPNOTSUPP/EINVAL（2026-11-08 实测），因此不启用 SATA ALPM。

  # 性能/功耗观测工具；intel_gpu_top 也补上了 bilibili.nix 文档里提到但当前未安装的命令。
  environment.systemPackages = with pkgs; [
    powertop
    linuxPackages.turbostat
    linuxPackages.cpupower
    intel-gpu-tools
  ];
}
