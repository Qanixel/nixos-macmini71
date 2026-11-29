# 音量忽大忽小：成因分析与自动平衡方案

本文是"防止音量忽大忽小、实现自动音量平衡"的完整方案，包含机型背景、
可选方案对比、已落地配置、验证步骤与回退路径。

## 1. 现象拆解

"音量忽大忽小"在桌面 Linux 上通常混着三件不同的事，解决手段也不同：

| 现象 | 根因 | 归属层 |
| --- | --- | --- |
| **A. 换歌/换视频，响度差一截** | 母带响度不同（流媒体普遍做 loudness normalization，本地文件往往没做） | 内容层 → 需要响度归一化 |
| **B. 同一首歌里音量自己抽动** | 自动增益时间常数太短，或增益在静音段被顶到极端值后回落 | 处理层 → autogain 参数 |
| **C. 音量超过 100% 后不线性 / 突然爆音** | PipeWire 的 `channelmix.max-volume` 截断、或 limiter 前级过载 | 路由层 → PipeWire + limiter |

本机历史情况：`modules/services/pipewire.nix` 早期给 USB DAC 设过
`channelmix.max-volume = 0.216`，导致音量滑块在某个百分比后完全失效（现象 C），
该设置已移除，DAC 现在使用 PipeWire 原生范围（100% = 1.0，默认上限 1.5）。

## 2. 可选方案对比

| 方案 | 能力 | 成本/风险 | 结论 |
| --- | --- | --- | --- |
| **EasyEffects `autogain`（EBU R128）** | 实时测 LUFS，把素材拉到统一目标响度；有 silence 冻结机制 | 常驻一个 DSP 进程，多一条输出链路 | **采用**，本仓库已配置 |
| EasyEffects `limiter` | 只削峰，不改平均响度 | 无 | **采用**，作为链路末端兜底 |
| EasyEffects `compressor`（多段） | 压动态，能让"小声变大" | 会改音色，音乐欣赏场景容易听出"被压过" | 不采用（可手动加，但默认关） |
| mpv / 播放器内 `--replaygain`、`--volume-normalization` | 逐文件响度分析 | 只覆盖单个播放器 | 可选补充（见 §5） |
| 各应用内音量归一化（浏览器、Spotify） | 各自内置 | 标准不统一，跨应用仍不一致 | 可选补充 |
| WirePlumber 层 `node.software-volume` / 软音量 | 不改响度 | 无 | 无关，不解决本问题 |
| 硬件侧（功放/音箱自带 AGC） | 无软件开销 | 破坏性小但多数设备没有 | 不适用 |

结论：**EasyEffects autogain + limiter 是这台机器上唯一能覆盖"所有应用"
的方案**，因为 `EffectsPipelines.processAllOutputs = true` 会把每个应用的输出
自动接到 EasyEffects 虚拟 sink，物理 DAC 仍是默认 sink（不设虚拟 sink 为默认，
避免环路和路由混乱）。

## 3. 已落地配置

文件：`home/audio.nix`。链路：`autogain#0` → `limiter#0`。

```nix
"autogain#0" = {
  bypass = false;
  target = -24.0;                       # 目标响度（LUFS），越低越安静
  reference = "Geometric Mean (MS)";    # 用哪条响度测量做参考
  "maximum-history" = 30;               # 增益积分窗口（秒）
  "silence-threshold" = -55.0;          # 低于此值判定为静音，冻结增益
  "input-gain" = 0.0;
  "output-gain" = 0.0;
};
"limiter#0" = {
  bypass = false;
  threshold = -1.5;                     # dBFS，只削峰
  "gain-boost" = false;
};
```

### 参数为什么是这些值

从 EasyEffects 8.3.2 源码（`src/autogain.cpp:270-312`）可以看到
`reference` 实际是 7 个枚举，标签列表在
`src/contents/kcfg/easyeffects_db_autogain.kcfg` 的 `referenceLabels`：

```
0 Momentary
1 Shortterm
2 Integrated
3 Geometric Mean (MSI)   = cbrt(momentary × shortterm × integrated)
4 Geometric Mean (MS)    = sqrt(|momentary × shortterm|)
5 Geometric Mean (MI)    = sqrt(|momentary × integrated)
6 Geometric Mean (SI)    = sqrt(|shortterm × integrated)
```

（`autogain.cpp` 里 case 4/5 的注释把它们都写成 MSI/MI 有笔误，以标签列表为准。）

- **`reference = "Geometric Mean (MS)"`**：1 秒瞬时响度与 3 秒短时响度的几何平均。
  `Momentary` 跟手最快但最容易抖；`Integrated` 太迟钝，换曲后要很久才拉平；
  MS 是两者的折中，属于"跨曲目跟得住、曲内不抽动"的档位。
- **`maximum-history = 30`**（默认 15）：这是增益调节的历史窗口长度，加大后
  短时电平起伏不会立刻推动增益。用户此前反馈的"抽动"主要来自这里，
  15 → 30 是最有效的一档；若仍抖可继续加（合法范围 6–3600）。
- **`silence-threshold = -55`**（默认 -70）：源码 `src/autogain.cpp:259` 有
  `if (momentary > settings->silenceThreshold() && !failed)`——低于阈值时**整段跳过，
  增益保持不动**。旧值 -70 太低，安静段落（环境音、留白、淡入淡出）仍被当作有声信号，
  于是增益被一路顶到上限，正片声音一回来又猛掉一截，这就是"抽动"最典型的形态。
  提到 -55 dBFS 让静音判定更早生效，直接消除这一现象。
- **`target = -24`**：EBU R128 默认是 -23 LUFS，这里略低 1 dB，
  给 limiter 保留更多余量；数值越低越安静（-20 比 -23 响，-26 比 -24 静）。
- **limiter `threshold = -1.5` + `gain-boost = false`**：只削峰不做自动增益补偿，
  避免 limiter 与 autogain 互相追逐产生呼吸感。

## 4. 验证与复核

```bash
systemctl --user is-active easyeffects          # 应为 active
wpctl status | sed -n '/ee_sink_group/,/^$/p'   # 应能看到 ee_soe_autogain / ee_soe_limiter
wpctl inspect @DEFAULT_AUDIO_SINK@ | grep -E 'node.name|channelmix'
# 默认 sink 必须仍是 alsa_output.usb-Musical_Fidelity...，且 channelmix 中无 max-volume

# 播放一段"安静对白 → 突然大音量"的素材，观察 autogain 的实际增益
journalctl --user -u easyeffects -b --no-pager | tail -30
```

判定标准：同一素材内音量不应再有"猛掉一截/猛涨一截"的台阶；
不同素材切换时不应有明显响度差。若仍有台阶，按 §6 顺序调参。

## 5. 可选叠加（默认未启用）

- **mpv 侧**：`mpv --replaygain=track --volume-max=100` 对本地音乐做逐文件响度归一化。
  与 EasyEffects 的 autogain 叠加会"双重归一化"，二者选一即可，优先保留
  EasyEffects（覆盖所有应用），mpv 侧只在追求极致准确的音乐欣赏时打开。
- **浏览器侧**：Firefox 无内置响度归一化，会被 EasyEffects 覆盖，无需单独配置。
- **mic 侧**：本机不做录音处理，未启用任何 input 链路。

## 6. 调参顺序（出现问题时按此顺序改）

1. **仍抽动** → 先加大 `maximum-history`（30 → 45 → 60）。
2. **抽动伴随"静音后突然变大"** → 提高 `silence-threshold`（-55 → -50）。
3. **整体偏吵/偏安静** → 调 `target`（每次 ±2 LUFS）；不要把 target 与 output-gain 一起改。
4. **峰值仍爆** → 降低 limiter `threshold`（-1.5 → -2.5），不要开 `gain-boost`。
5. **想更响但不想爆** → 先调功放/DAC 的模拟音量，再考虑 autogain `output-gain` 的负值（-3/-6）。

改完必须 `nixos-rebuild switch` 后 `systemctl --user restart easyeffects`，
仅重建不会重启已在运行的 user service。

## 7. 回退

- 关掉整套处理：`systemctl --user stop easyeffects`（临时）或把
  `services.easyeffects.enable` 改为 `false`（持久）。
- 只关 autogain 保留 limiter：`"autogain#0".bypass = true`。
- 完全回到旧行为：`sudo nixos-rebuild switch --rollback`。
- 注意：本机没有 `pactl`，排查要用 `wpctl` / `pw-top` / `pavucontrol`。
