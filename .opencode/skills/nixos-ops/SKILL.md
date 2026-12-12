---
name: nixos-ops
description: 操作 /home/qanix/nixos-macmini71 的 NixOS 配置仓库时使用；包含验证命令、安全边界、关机窗口和已知坑。
---

# NixOS Macmini 运维

## 先读

- `AGENTS.md`：操作手册、R1–R9 工作约定与已知坑。
- `docs/`：原理、实测数据和调参顺序。

## 安全边界

- `nixos-rebuild switch` 默认由用户执行；只有当次对话明确授权才可运行。
- 未经明确要求，不运行 `nix flake update`、`nix-collect-garbage`、`git push`、`git reset --hard`、`rm -rf`。
- 每天 21:45 自动关机，07:15 唤醒；长构建避开这个窗口。
- 音频验证优先静默流；外放测试音先征得同意。

## 验证

```bash
# 语法（包含未跟踪文件）
nix-instantiate --parse $(git ls-files --cached --others --exclude-standard '*.nix') >/dev/null

# 求值
nix eval --raw .#nixosConfigurations.Macmini.config.system.build.toplevel.drvPath

# 构建
nix build --no-link .#nixosConfigurations.Macmini.config.system.build.toplevel
```

也可用 `just check` / `just build` / `just fmt`。
Agent 的 shell 是非交互 zsh，`nu`/`nev` 等别名不存在，用完整命令。

## 改完不要忘

- 新增 `home/*.nix` 要 import 到 `home/default.nix`。
- 新增 `modules/**/*.nix` 要 import 到 `hosts/Macmini/default.nix`。
- `nixos-rebuild switch` 不会重启 EasyEffects；改音频后 `systemctl --user restart easyeffects`。

## 桌面 / 输入法 / 剪贴板

- 输入法：fcitx5 + Rime 雾凇；`fcitx5-remote -n` 看当前方案，`-s rime` 切换，`-r` 重载，`fcitx5-diagnose` 排查。
- 用户补丁在 `~/.local/share/fcitx5/rime/default.custom.yaml`；旧 `~/.config/fcitx5/profile` 的 pinyin 默认值由 activation 一次性迁移，之后 GUI 配置仍优先。
- Clipman 只保留一个 autostart；`ls ~/.config/autostart/*clipman*` 应只有一个文件。
- `GTK_IM_MODULE` 等由 `/etc/set-environment` 提供；改完要重新登录 XFCE 才进现有会话。
- X11 剪贴板：`xclip -selection clipboard -o` 读，`printf ... | xclip -selection clipboard` 写；不要用 `wl-copy`。
- `just desktop` 可一次查看 fcitx5、XFCE 快捷键和 Clipman 状态。
- SSH 只允许 `qanix`；客户端 agent 是 `gcr-ssh-agent`，不要再开 `programs.ssh.startAgent`。
