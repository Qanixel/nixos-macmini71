{ config, lib, ... }:

{
  # 实验开关：sched_ext（scx_loader + scx_bpfland，CachyOS 的默认调度器）。
  # 2C/4T 机器收益不确定，默认关闭；启用后若桌面卡顿/SSH 异常，改回 false 并重建。
  options.my.performance.schedExt.enable = lib.mkEnableOption ''
    sched_ext 调度器试验（scx_loader + scx_bpfland）；默认关闭。
  '';

  config = lib.mkIf config.my.performance.schedExt.enable {
    services.scx-loader = {
      enable = true;
      config = {
        default_sched = "scx_bpfland";
        default_mode = "Auto";
      };
    };
  };
}
