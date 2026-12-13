# 音量忽大忽小：成因、实测与调参

这台 Mac mini 作为客厅背景音乐播放器时的响度问题。**数字全部来自本机实测**。
操作要点（rc 优先级、静默验证、流音量）在 `AGENTS.md` §7「音频」，这里只讲原理、数据和调参。

## 1. 现象拆解

「音量忽大忽小」混着五件不同的事，手段也不同：

| 现象 | 根因 | 归属层 |
| --- | --- | --- |
| A. 换歌/换视频响度差一截 | 母带响度不同，流媒体做了归一化、本地文件往往没有 | 内容层 → 响度归一 |
| B. 同一首歌里自己抽动 | 自动增益时间常数太短，或静音段增益被顶到极端值后回落 | 处理层 → autogain |
| C. 起播瞬间剧增 | 自动增益从 1.0 起步，靠攻放慢慢收敛 | 处理层 → 前置压缩 |
| D. 安静片段环境音被抬高 | 自动增益的目标是「一切拉到 target」，环境音也被拉上来 | 处理层 → silence 门限 |
| E. 不同软件默认音量差很多 | WirePlumber 逐应用记住流音量 | 路由层 → 应用流音量 |

本机早期还给 USB DAC 设过 `channelmix.max-volume = 0.216`，导致音量滑块某点之后完全失效，
已移除，现在用 PipeWire 原生范围（100% = 1.0，上限 1.5）。

## 2. 两个关键根因

**2.1 autogain 实际处于旁路。** preset 写 `bypass = false`，运行态
`~/.config/easyeffects/db/autogainrc` 却是 `bypass=true`。EasyEffects 里
`db/<plugin>rc` 优先级高于 preset，所以整条链等于直通——实测安静片段进 −43.8 LUFS、
出 −43.8 LUFS，一个字节都没处理。所以「自带的自动调节不好用」的第一层原因不是参数，
而是**它根本没在工作**。

**2.2 应用流音量相差 43 dB。** `stream-properties` 里（`restore-props = true`）
bilibili `3.548`（+11 dB）、spotify `0.025`（−32 dB）。这条增益作用在 EasyEffects
**之前**，链路内任何响度处理都要先面对一个已被放大 11 dB 的信号。

## 3. 方案对比

| 方案 | 能力 | 结论 |
| --- | --- | --- |
| autogain（EBU R128） | 拉到统一目标响度 | **部分采用**：能拉平跨曲目，但会把安静段硬拉到 target |
| limiter | 只削峰 | **采用**：末端兜底，不 boost |
| compressor（向下） | 只压过响段，永不提升安静段 | **采用**：放在 autogain 之前，解决起播剧增 |
| compressor（向上） | 让小声变大 | 不采用：正是「环境音被抬高」的来源 |
| mpv `--replaygain` | 逐文件响度分析 | 可选补充，只覆盖单个播放器 |
| 硬件 AGC | 无软件开销 | 本机功放不具备 |

## 4. 实测数据

测试信号是 ffmpeg 合成的 440 Hz 正弦，电平精确可控（安静 −43.8 LUFS、正常音乐 −9.8 LUFS、
起播冲击＝0.5 s 高电平后接平稳段）。用 `pw-record` 从 DAC 的 monitor 端口回录，
ffmpeg `ebur128` 每 0.1 s 算一次瞬时响度，与输入逐段比对。

| 配置 | 安静片段(−43.8) | 起播瞬态 | 稳态 |
| --- | --- | --- | --- |
| 仅 autogain，sil=−55，target=−24 | −24.0（**抬 +20 dB**） | −13 | −24 |
| 仅 autogain，sil=−35，target=−20 | −19.9（**抬 +24 dB**） | −14 | −20 |
| 仅向下压缩，无 autogain | −33.0（不动） | −11 | 不归一 |
| **compressor → autogain → limiter**（sil=−28, target=−22） | **−32.8（只抬 +11 dB）** | **−19** | **−22** |

结论：

- **silence-threshold 必须给到 −28 附近。** −35 不够：安静内容一旦被抬过阈值就重新进入
  增益环，最终仍被拉到接近 target。−28 时安静段稳定在 −32.8。
- **autogain 单独救不了起播。** 它的增益从 1.0 起步，`attack_time = 0.1s`、
  `release_time = 0.4s`，前 0.3～0.5 秒基本直出。切换 `reference`
  （Momentary / Shortterm / MS / MSI）对起播段毫无差别（都是 −13 起），因为它只影响
  收敛后的取值，不影响初始收敛速度。
- **前置向下 compressor 才咬得住。** `attack = 5ms`，在 autogain 还没反应时先压下去，
  起播从 −13 降到 −19。
- 前置限幅器（`limiter` 放最前、阈值 −12）也能压起播，但会连带压掉正常段，副作用更大，未采用。

## 5. 落地参数

文件 `home/audio.nix`，链路 `compressor#0 → autogain#0 → limiter#0`。

```nix
"compressor#0" = {
  mode = "Downward";       # 只向下压，永不提升安静段
  attack = 5.0;            # ms，咬住起播
  release = 250.0;         # ms，避免逐字呼吸
  threshold = -16.0;
  ratio = 4.0;
  knee = -6.0;
  makeup = 0.0;            # 关键：不做补偿增益
  "boost-amount" = 0.0;    # 关键：关闭向上补偿
};
"autogain#0" = {
  target = -22.0;                    # 比 EBU R128 默认 -23 略低，给 limiter 留余量
  reference = "Geometric Mean (MS)"; # 1s 瞬时与 3s 短时的几何平均
  "maximum-history" = 30;            # 增益积分窗口（秒），越大越稳
  "silence-threshold" = -28.0;       # 低于此值整段跳过、增益冻结
};
"limiter#0" = {
  threshold = -1.5;
  "gain-boost" = false;    # 只削峰，不做自动增益补偿
};
```

参数依据：`reference` 是 7 个枚举，`Geometric Mean (MS)` = 枚举 4 = sqrt(|momentary × shortterm|)；
MS 折中——Momentary 最跟手但最抖，Integrated 太迟钝。`silence-threshold` 的行为见
`src/autogain.cpp:258`（低于阈值整段跳过，`internal_output_gain` 保持不动）。
`maximum-history` 合法范围 6–3600，默认 15。compressor 的 `makeup` 与 `boost-amount`
必须为 0，否则又变成向上补偿。

## 6. 调参顺序

每次只动一项：

1. **整体太响/太轻** → autogain `target`（±2 LUFS 一档）。
2. **安静片段仍被抬太多** → `silence-threshold` 往上调（−28 → −26 → −24）。
3. **起播仍有冲击** → compressor `threshold` 降（−16 → −18）或 `ratio` 提到 6。
4. **音乐没动态** → `ratio` 降到 3 或抬高 `threshold`。
5. **峰值仍爆** → limiter `threshold` 降（−1.5 → −2.5），别开 `gain-boost`。
6. **某个应用单独偏响** → `wpctl set-volume <stream-id>` 调那个应用，别动全局。

改完必须重建**并且** `systemctl --user restart easyeffects`。

## 7. 回退

- 临时全关：`systemctl --user stop easyeffects`。
- 只关一级：把对应插件 `bypass` 改 `true`。
- 完全回退：`nroll`（`nixos-rebuild switch --rollback`）。
- 本机没有 `pactl`，排查用 `wpctl` / `pw-top` / `pavucontrol`。
- GUI 调参后行为「不按 preset 来」：说明 `db/*.rc` 又把它盖住了，删掉对应 rc 再重启 easyeffects。
