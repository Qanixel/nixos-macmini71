{ pkgs, ... }:

{
  # EasyEffects 的前置：PipeWire + ALSA/PulseAudio 兼容层。
  # 时钟/量化器用内置默认值（48 kHz / 1024），要改写在 extraConfig.pipewire.*；
  # 写进 wireplumber.extraConfig 不生效。音量范围保持原生，峰值保护由 EasyEffects limiter 负责。
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  # 压缩器/限幅器需要实时优先级，否则高负载时爆音。
  security.rtkit.enable = true;

  # 图形化音量控制在桌面模块；这里只补 alsamixer / aplay 供排查。
  environment.systemPackages = [ pkgs.alsa-utils ];
}
