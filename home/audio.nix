{ ... }:

{
  # EasyEffects 按上游推荐方式工作：
  #   - 物理声卡（USB DAC）保持系统默认 sink；
  #   - processAllOutputs 把应用输出自动接到 EasyEffects 虚拟 sink；
  #   - 不把 EasyEffects 自己设为默认 sink，避免环路和路由混乱。
  services.easyeffects = {
    enable = true;

    # 启动时加载下面定义的 output preset。
    preset = {
      output = "Macmini";
    };

    # 基础链路：autogain 做 EBU R128 响度归一化，limiter 兜底峰值。
    # target 的数值越低越安静：-24 LUFS 比 EBU R128 默认的 -23 略低。
    # 若整体仍偏大，可先把 autogain 的 output-gain 调到 -3 / -6，再考虑更低 target。
    # 日常微调可以在 EasyEffects GUI 里做；GUI 修改只影响运行态，固化需改回这里。
    #
    # 关于「音量忽大忽小」的抑制（详见 docs/audio-loudness.md）：
    #   - reference 用 Geometric Mean (MS)（1 秒瞬时值的几何平均），
    #     比 Shortterm 平滑、比 Integrated 跟手，适合跨曲目/跨视频切换。
    #   - maximum-history 从 15 秒加到 30 秒：增益积分窗口更长，
    #     短时电平波动不会立刻推动增益，抖动明显减少。
    #   - silence-threshold 从 -70 提到 -55 dBFS：安静段落（环境音、留白、
    #     淡入淡出）更早被判定为静音并**冻结**当前增益，避免"静音时把增益
    #     顶到上限、声音一回来又猛掉一截"的经典抽动。
    #   - limiter 保持在链路末尾且不 boost，只削峰不改平均响度。
    extraPresets = {
      Macmini = {
        output = {
          blocklist = [ ];

          plugins_order = [
            "autogain#0"
            "limiter#0"
          ];

          "autogain#0" = {
            bypass = false;
            target = -24.0;
            reference = "Geometric Mean (MS)";
            "maximum-history" = 30;
            "silence-threshold" = -55.0;
            "input-gain" = 0.0;
            "output-gain" = 0.0;
          };

          "limiter#0" = {
            bypass = false;
            threshold = -1.5;
            "gain-boost" = false;
          };
        };
      };
    };

    settings = {
      EffectsPipelines.processAllOutputs = true;
      StreamOutputs.useDefaultOutputDevice = true;
    };
  };
}
