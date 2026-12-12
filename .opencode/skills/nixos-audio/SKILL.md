---
name: nixos-audio
description: 排查 Macmini 的 PipeWire/EasyEffects 音量、链路、应用流音量问题时使用；包含静默验证和不要外放的约束。
---

# 音频排查

- 链路是 `compressor#0 → autogain#0 → limiter#0`，定义在 `home/audio.nix`。
- `~/.config/easyeffects/db/<plugin>rc` 优先于 preset；`home.activation` 会删这些 rc，所以 GUI 微调重建后会丢。
- `ee_soe_*` 只在有活跃音频流时出现。静默验证：把 sink 压到 `0.02`，播一段静音 WAV 到 `easyeffects_sink`，再 `pw-cli ls Node | grep ee_soe_`，应看到三个节点；测完还原音量。
- WirePlumber 逐应用流音量在 `~/.local/state/wireplumber/stream-properties`，真正生效的是 `channelVolumes`；不要关闭全局 `restore-props`。
- 本机没有 `pactl`，用 `wpctl` / `pavucontrol` / `pw-top`。
- 先读 `docs/audio-loudness.md`；外放测试音先征得同意。
