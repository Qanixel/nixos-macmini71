{ pkgs, ... }:

{
  # ═══════════════════════════════════════════════════════════
  #  3) 音频：PipeWire（EasyEffects 的前置条件）
  # ═══════════════════════════════════════════════════════════
  #  EasyEffects 是 PipeWire 的效果器，必须先有 PipeWire。
  #  PipeWire 同时提供 PulseAudio 兼容层，
  #  所以老的 PulseAudio 程序（浏览器、mpv）无需任何改动。
  services.pipewire = {
    enable = true;
    alsa.enable = true; # 让 ALSA 程序经 PipeWire 出声
    pulse.enable = true; # 兼容层：让 PulseAudio 程序照常工作

    # 采样率与缓冲当前用 PipeWire 内置默认值（48 kHz / 1024 frames）。
    # 要改就写在这里——它生成 /etc/pipewire/pipewire.conf.d/<name>.conf：
    #
    #   extraConfig.pipewire."10-clock-rate".context.properties = {
    #     "default.clock.rate" = 48000;
    #     "default.clock.quantum" = 1024;
    #   };
    #
    # 不要写进 wireplumber.extraConfig：那是 wireplumber 的配置，
    # context.properties 在那里只用于 log/profile 片段，时钟不生效。
    #
    # 这里刻意不设置 channelmix.max-volume / lock-volumes：
    # 设备音量使用 PipeWire 原生范围，滑块全量程有效。
    # 峰值保护由 EasyEffects 的 limiter 负责（见 home/audio.nix）。
  };

  # 实时调度权限：EasyEffects 的压缩器/限幅器需要实时优先级，
  # 否则在 CPU 负载高时会产生爆音（老 CPU 尤其明显）。
  security.rtkit.enable = true;

  # 图形化音量控制由 xfce 桌面模块提供（pavucontrol 随 pulse.enable 自动加入）；
  # 这里只补 alsamixer / aplay：排查声卡问题时比图形界面有用。
  environment.systemPackages = [ pkgs.alsa-utils ];
}
