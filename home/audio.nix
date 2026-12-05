{ lib, ... }:

{
  # EasyEffects 按上游推荐方式工作：
  #   - 物理声卡（USB DAC）保持系统默认 sink；
  #   - processAllOutputs 把应用输出自动接到 EasyEffects 虚拟 sink；
  #   - 不把 EasyEffects 自己设为默认 sink，避免环路和路由混乱。
  #
  # 链路：compressor(只向下) → autogain → limiter
  # 设计取舍与实测数据见 docs/audio-loudness.md。
  services.easyeffects = {
    enable = true;

    preset = {
      output = "Macmini";
    };

    # ── 为什么不是「只有 autogain」──────────────────────────
    # 纯 autogain + limiter 实测有两个不可接受的副作用：
    #   1. 起播瞬时过响：增益从 1.0 起步，靠 0.1s/0.4s 的攻放时间慢慢收敛，
    #      前 0.3~0.5 秒基本是原样直出。起播冲击越猛，这一段越响。
    #   2. 安静片段被过度抬升：autogain 的目标是把一切拉到 target，
    #      所以 −43.8 LUFS 的环境音会被抬到约 −20 LUFS（+24 dB），
    #      听感就是「没人说话时底噪/环境声突然变大」。
    # silence-threshold 只能冻结「已经低于阈值」的段落，而安静内容
    # 一旦被抬过阈值就重新进入增益环，所以单靠它救不回来。
    #
    # 因此把「压掉过响」和「拉平响度」拆成两级：
    #   compressor：只向下压缩，永不提升安静段，先把起播/爆点压住；
    #   autogain  ：在已压过的信号上做响度归一，target 定成 -22 LUFS；
    #   limiter   ：末端兜底峰值，不 boost。
    #
    # 参数依据（EasyEffects 8.3.2 源码 / kcfg 取值范围）：
    #   autogain.reference = "Geometric Mean (MS)"（枚举 4）
    #     1s 瞬时与 3s 短时的几何平均：跨曲目跟得住，曲内不抽动。
    #   autogain.silence-threshold = -28 dBFS
    #     低于此值整段跳过、增益冻结（autogain.cpp:258 的早退分支）。
    #     实测 -35 仍会把安静内容抬到 -19.9；-28 时安静段稳定在 -32.8，
    #     只抬约 11 dB，属于「听得清但不吵」的范围。
    #   autogain.maximum-history = 30 s：增益积分窗口，越大越稳。
    #   autogain.target = -22 LUFS：比 EBU R128 的 -23 略低，给 limiter 留余量。
    #   compressor.threshold = -16 / ratio = 4 / attack 5ms / release 250ms
    #     5ms 攻放足够快，能咬住起播冲击；250ms 释放避免逐字呼吸。
    extraPresets = {
      Macmini = {
        output = {
          blocklist = [ ];

          plugins_order = [
            "compressor#0"
            "autogain#0"
            "limiter#0"
          ];

          "compressor#0" = {
            bypass = false;
            "input-gain" = 0.0;
            "output-gain" = 0.0;
            mode = "Downward";
            attack = 5.0;
            release = 250.0;
            "release-threshold" = -80.01;
            threshold = -16.0;
            ratio = 4.0;
            knee = -6.0;
            makeup = 0.0;
            "boost-threshold" = -72.0;
            "boost-amount" = 0.0;
          };

          "autogain#0" = {
            bypass = false;
            "input-gain" = 0.0;
            "output-gain" = 0.0;
            target = -22.0;
            reference = "Geometric Mean (MS)";
            "maximum-history" = 30;
            "silence-threshold" = -28.0;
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

  # EasyEffects 的 GUI/运行态参数写在 ~/.config/easyeffects/db/<plugin>rc，
  # 优先级高于 preset 文件。曾经因此出现过「preset 写 bypass=false，
  # 运行态却是 bypass=true」——整条链实际是直通，等于没生效。
  # 每次 rebuild 清掉这些缓存，让 preset 成为唯一事实来源；
  # 代价是 GUI 里的临时微调会被重置，想长期保留就写回本文件。
  home.activation.easyeffectsResetRuntimeDb = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -d "$HOME/.config/easyeffects/db" ]; then
      run rm -f "$HOME/.config/easyeffects/db/autogainrc" \
                "$HOME/.config/easyeffects/db/compressorrc" \
                "$HOME/.config/easyeffects/db/limiterrc"
    fi
  '';
}
