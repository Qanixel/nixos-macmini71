# 音量忽大忽小：成因、实测与落地配置

本文记录这台 Mac mini 作为客厅背景音乐播放器时，音量平衡问题的成因分析、
实测数据、最终配置与调参方法。**所有数字都来自本机实测**，不是推测。

## 1. 现象拆解

"音量忽大忽小"混着四件不同的事，解决手段也不同：

| 现象 | 根因 | 归属层 |
| --- | --- | --- |
| **A. 换歌/换视频，响度差一截** | 母带响度不同（流媒体普遍做 loudness normalization，本地文件往往没做） | 内容层 → 响度归一化 |
| **B. 同一首歌里音量自己抽动** | 自动增益时间常数太短，或静音段增益被顶到极端值后回落 | 处理层 → autogain 参数 |
| **C. 起播瞬间音量剧增** | 自动增益从 1.0 起步，靠攻放时间慢慢收敛，前 0.3～0.5 s 基本直出；起播冲击越猛越明显 | 处理层 → 需要前置压缩 |
| **D. 安静片段环境音量被抬得过大** | 自动增益的目标是「一切拉到 target」，环境音也会被拉上来 | 处理层 → silence 门限 |
| **E. 不同软件默认音量差很多** | WirePlumber 的 `node.stream.restore-props` 逐应用记住了流音量 | 路由层 → 应用流音量 |

本机历史情况：`modules/services/pipewire.nix` 早期给 USB DAC 设过
`channelmix.max-volume = 0.216`，导致音量滑块在某个百分比后完全失效，
该设置已移除，DAC 现在使用 PipeWire 原生范围（100% = 1.0，默认上限 1.5）。

## 2. 两个被实测确认的关键根因

### 2.1 autogain 实际是「旁路」状态

`home/audio.nix` 生成的 preset 里写着 `bypass = false`，但运行态
`~/.config/easyeffects/db/autogainrc` 是 `bypass=true`。

EasyEffects 的参数优先级是 **`~/.config/easyeffects/db/<plugin>rc` > preset 文件**。
这些 rc 是 GUI / 本地状态缓存，一旦存在就会盖掉 preset。当时整条链路等于直通：

```
安静片段输入 -43.8 LUFS  →  输出 -43.8 LUFS   （一个字节都没处理）
```

所以"自带的自动调节不好用"的第一层原因不是参数没调好，而是**它根本没在工作**。

现已用 `home.activation.easyeffectsResetRuntimeDb` 在每次 activation 时删除
`autogainrc` / `compressorrc` / `limiterrc`，让 preset 成为唯一事实来源。
代价：GUI 里的临时微调会被重置——想长期保留就写回 `home/audio.nix`。

### 2.2 每个应用被记住了不同的流音量

`~/.local/state/wireplumber/stream-properties` 里（`restore-props = true`）：

```
bilibili      3.548  (+11 dB)   ← 起播巨响的直接来源
spotify       0.025  (-32 dB)
music role    0.031  (-30 dB)
SPlayer-Next  1.000
```

bilibili 与 spotify 相差 **43 dB**。这个增益作用在 EasyEffects **之前**，
所以任何链路内的响度处理都要先面对一个已经被放大 11 dB 的信号。

处理办法见 §6。

## 3. 方案对比

| 方案 | 能力 | 实测结论 |
| --- | --- | --- |
| autogain（EBU R128） | 把素材拉到统一目标响度 | **部分采用**：能拉平跨曲目响度，但会把安静段硬拉到 target（§4） |
| limiter | 只削峰，不改平均响度 | **采用**：末端兜底，不 boost |
| compressor（向下） | 只压过响段，永不提升安静段 | **采用**：放在 autogain 之前，解决起播剧增 |
| compressor（向上/多段 upward） | 能让"小声变大" | 不采用：正是"环境音量被抬过大"的来源 |
| mpv `--replaygain` | 逐文件响度分析 | 可选补充，只覆盖单个播放器 |
| 硬件 AGC | 无软件开销 | 本机功放不具备 |

## 4. 实测数据（本机，EBU R128，`pw-record` 从 DAC monitor 端口回录）

测试信号为 ffmpeg 合成的 440 Hz 正弦，电平精确可控：
安静片段 −43.8 LUFS、正常音乐 −9.8 LUFS、起播冲击（0.5 s 高电平后接平稳段）。

| 配置 | 安静片段(−43.8) | 起播瞬态 | 稳态 |
| --- | --- | --- | --- |
| 仅 autogain，sil=−55，target=−24 | −24.0（**抬 +20 dB**） | −13 | −24 |
| 仅 autogain，sil=−35，target=−20 | −19.9（**抬 +24 dB**） | −14 | −20 |
| 仅向下压缩，无 autogain | −33.0（不动） | −11 | 不归一 |
| **compressor → autogain → limiter**（sil=−28, target=−22） | **−32.8（只抬 +11 dB）** | **−19** | **−22** |

结论：

- **silence-threshold 必须给到 −28 附近**。−35 不够：安静内容一旦被抬过阈值，
  就重新进入增益环，最终仍被拉到接近 target。−28 时安静段稳定在 −32.8 LUFS。
- **autogain 单独无法解决起播剧增**。它的增益从 1.0 起步，`attack_time = 0.1s`、
  `release_time = 0.4s`（`src/autogain.hpp:98`），前 0.3～0.5 秒基本是原样直出。
  实测切换 `reference`（Momentary / Shortterm / MS / MSI）对起播段毫无差别
  （都是 −13 起），因为它只影响收敛后的取值，不影响初始收敛速度。
- **前置向下 compressor 才咬得住起播**：`attack = 5ms`，在 autogain 还没反应时
  先把高电平压下去，起播从 −13 降到 −19。
- 前置限幅器（`limiter#0` 放在最前，阈值 −12）也能压起播，但它会连带压掉
  正常段，副作用比 compressor 大，未采用。

## 5. 已落地配置

文件：`home/audio.nix`。链路：`compressor#0` → `autogain#0` → `limiter#0`。

```nix
"compressor#0" = {
  mode = "Downward";       # 只向下压，永不提升安静段
  attack = 5.0;            # ms，咬住起播冲击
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

### 参数依据

- `reference` 是 7 个枚举，标签见 `src/contents/kcfg/easyeffects_db_autogain.kcfg`
  的 `referenceLabels`。`Geometric Mean (MS)` = 枚举 4 = sqrt(|momentary × shortterm|)。
  `Momentary` 跟手最快但最抖；`Integrated` 太迟钝；MS 是折中。
- `silence-threshold` 的行为见 `src/autogain.cpp:258`：
  `if (momentary > settings->silenceThreshold() && !failed)`——低于阈值时整段跳过，
  `internal_output_gain` 保持不动。
- `maximum-history` 合法范围 6–3600，默认 15。
- `compressor` 的 `makeup` 与 `boost-amount` 必须为 0，否则又变成"向上补偿"，
  会重现"安静段被抬高"。

## 6. 各应用流音量（B 站起播巨响的另一半原因）

即使链路修好了，如果 bilibili 这条流本身是 152%，起播仍然会比别的应用响。
两种处理方式，按需选用：

> 2026-12-06 更新：bilibili 那条已从 `channelVolumes: [3.548132, …]` 修正为 `[1.0, …]`，
> 原文件备份在 `~/.local/state/wireplumber/stream-properties.bak-*`。
> 注意实际生效的是 `channelVolumes`，同一条记录里的 `volume` 常常已经是 1.000000。

**a) 把 bilibili 拉回 100%（推荐，一次性）**

```bash
wpctl status | sed -n '/Streams/,$p'        # 找到 bilibili 的节点 id
wpctl set-volume <id> 1.0                   # 归一到 100%
```

之后 `restore-props` 会把 1.0 记下来，下次起播就是正常电平。

**b) 让 EasyEffects 无视应用自带音量（更彻底）**

在 `~/.config/easyeffects/db/easyeffectsrc` 里把 `StreamOutputs` 的设置改为
不恢复应用流音量，或直接关掉 WirePlumber 的 `node.stream.restore-props`
（这会影响所有应用的音量记忆，属于全局行为改变，要谨慎）：

```bash
wpctl settings node.stream.restore-props false
```

本仓库采用 (a)：保留用户手动调音量的能力（每个应用各自记忆音量），
只把明显异常的 152% 纠正回 100%。

## 7. 用户手动调节空间

链路设计上刻意保留了手动调节：

- 物理 DAC 仍是系统默认 sink，XFCE 音量滑块直接控制它，**任何时候都有效**。
- 各应用的流音量（`wpctl set-volume <stream-id>`）仍然独立记忆，
  用户把某个应用调小，会一直保持。
- EasyEffects 只做「限幅 + 响度对齐」，不接管音量控制权；
  不会出现"调了滑块但声音不变"的情况。
- 数字满刻度仍是 1.0；超过 100%（最高 1.5）属于数字增益，
  limiter 只处理峰值，不替代功放音量。

## 8. 验证与复核

```bash
systemctl --user is-active easyeffects                  # active
wpctl status | grep -E 'ee_soe_'                        # 应看到 compressor/autogain/limiter
cat ~/.config/easyeffects/db/autogainrc                 # bypass 不应为 true
cat ~/.local/share/easyeffects/output/Macmini.json      # 与 home/audio.nix 一致
wpctl get-volume @DEFAULT_AUDIO_SINK@                   # 滑块有效
```

实测方法（需要短暂外放，注意音量）：

```bash
# 1) 生成已知响度的测试片段
ffmpeg -f lavfi -i "sine=frequency=440:duration=15,volume=-19dB" -ac 2 out.wav

# 2) 从 DAC 的 monitor 端口回录（不能用默认 recorder，它会绑到麦克风）
pw-record --rate 48000 --channels 2 --format s16 rec.wav &
pw-link alsa_output.usb-Musical_Fidelity_..._DAC_24_96-00.analog-stereo:monitor_FL pw-record:input_FL
pw-link alsa_output.usb-Musical_Fidelity_..._DAC_24_96-00.analog-stereo:monitor_FR pw-record:input_FR
pw-play --target easyeffects_sink out.wav

# 3) 量化
ffmpeg -i rec.wav -af ebur128=peak=true -f null -
```

## 9. 调参顺序

按这个顺序改，每次只动一项：

1. **整体太响/太轻** → 改 autogain `target`（±2 LUFS 为一档）。
2. **安静片段仍被抬得过多** → 把 `silence-threshold` 往上调（−28 → −26 → −24）。
3. **起播仍有冲击** → 降 compressor `threshold`（−16 → −18）或提高 `ratio`（4 → 6）。
4. **人声/音乐被压得没动态** → 降 compressor `ratio`（4 → 3）或抬高 `threshold`。
5. **峰值仍爆** → 降 limiter `threshold`（−1.5 → −2.5），不要开 `gain-boost`。
6. **某个应用单独偏响/偏轻** → 用 `wpctl set-volume <stream-id>` 调该应用，
   不要去动全局参数。

改完必须 `nixos-rebuild switch` 且 `systemctl --user restart easyeffects`；
仅重建不会重启已在运行的 user service。

## 10. 回退

- 临时关掉整套处理：`systemctl --user stop easyeffects`。
- 只关某一级：把对应插件的 `bypass` 改为 `true`。
- 完全回退：`sudo nixos-rebuild switch --rollback`。
- 本机没有 `pactl`，排查用 `wpctl` / `pw-top` / `pavucontrol`。
- 若 GUI 调参后行为"不按 preset 来"：说明 `db/*.rc` 又把它盖住了，
  删掉对应 rc 再 `systemctl --user restart easyeffects`。
