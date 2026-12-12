# AGENTS.md — Macmini（Mac Mini 7,1）运维手册

面向接手这台机器的 Agent / 维护者。**只写「不知道就会出错」的事**；
原理、方案对比与实测数据在 `docs/`，需要时再读，不要在这里重复。

> 默认权限：Agent 可编辑、`nix eval`、`nix build`、做运行态检查；
> **`nixos-rebuild switch` 由用户执行**，除非当次对话明确授权。
> 这台机器同时是客厅音乐播放器，验证音频优先用静音流，外放测试音先征得同意。

## 0. 工作约定（R1–R9）

- **R1** 重建权：Agent 可编辑、`nix eval`、`nix build`、做运行态检查；`nixos-rebuild switch` 默认由用户执行，仅在当次对话明确授权后由 Agent 执行。
- **R2** 每次改动走「编辑 → `nix-instantiate --parse` → `nix eval` → 构建 → 用户 switch → 运行态复核」；不得跳过求值直接重建。
- **R3** 每天 21:45 自动关机、07:15 唤醒。长构建与部署要避开这个窗口，否则会被切断。
- **R4** 文档分工：AGENTS.md 只写「不知道就会出错」的操作事实；原理、方案对比与实测数据写 `docs/`，两边不重复。
- **R5** 文档精简取舍由 Agent 自行判断，关键事实可整合归纳；目标是明显更短、无重复、读一遍即可动手。
- **R6** 物理机正作为客厅音乐播放器使用：验证优先用静音流/链路检查，外放测试音需先征得同意。
- **R7** 分层规则：系统模块放 `modules/<system|hardware|services|desktop>/`，用户模块放 `home/`，自打包软件放 `pkgs/` 且不 import 任何模块；挂载点只有 `hosts/Macmini/default.nix` 与 `home/default.nix`。
- **R8** 禁止手改 `hosts/Macmini/hardware-configuration.nix`；`nixos-generate-config` 的产物需手动覆盖到该路径。
- **R9** 提交前确认无私钥/token 进仓库；GitHub 用仓库级 Deploy Key，push 用 `npush`（`git push origin main`）。

## 1. 任务边界与澄清

- 指令优先级：系统/运行环境 > 用户当前消息 > 本文件 > `docs/`。
- 目标、范围、成功标准不明确时，**先问一个简短问题**，不要猜着改。典型歧义：
  - “优化 / 清理 / 修复 / 更新 / 装一下”但没说是稳定性、性能、启动时间、磁盘还是安全；
  - 同时有多个候选文件、选项或目录；
  - 涉及删除、回滚、升级内核、外放音频、`git push`、`nixos-rebuild switch`；
  - 文档与配置冲突。
- 只读调查先报告发现和方案，等确认再改；明确的小改动可直接做，但不得扩大范围。
- 不擅自运行 `nix flake update`、`nix-collect-garbage`、`git push`、`git reset --hard`、`rm -rf`。
- 不声称未运行的检查通过；不把“能求值”说成“能启动”。
- 需要用户执行的动作（switch、重启、外放测试）要明确标注。

## 2. 设备

| | |
| --- | --- |
| 硬件 / 系统 | Mac Mini 7,1（Haswell）/ NixOS 27.05 unstable，x86_64-linux |
| 主机 | `Macmini`，`192.168.1.132:22`，用户 `qanix`（wheel，sudo 免密） |
| 仓库 | `/home/qanix/nixos-macmini71`；远端 `Qanixel/nixos-macmini71`（Deploy Key） |
| 引导 | systemd-boot，保留最近 5 代；`/boot` 为 vfat |
| 定时 | **每天 21:45 自动关机，07:15 RTC 唤醒**（`modules/services/timer.nix`，Asia/Shanghai） |
| 清理 | 每周 Nix GC，删除 7 天前且未被引用的 store 路径 |

**21:45 之后机器离线**，长构建会被直接切断（曾因此丢掉整次构建）。跨夜工作要么赶在 21:45 前结束，要么等次日 07:15 之后。

## 3. 连接

本机就是目标机，直接在本机操作即可。从开发机访问时，客户端 `~/.ssh/config` 配
`Host Macmini`、`HostName 192.168.1.132`、`User qanix`、`IdentityFile ~/.ssh/id_ed25519`。

```bash
ssh Macmini
scp x.nix Macmini:/home/qanix/nixos-macmini71/
```

- 回传文件别带 owner：`rsync -rlpt --no-owner --no-group`（普通用户无权 chown）。
- 断线不丢会话：`linger` + zellij，重连后 `zellij attach`。
- VS Code Remote-SSH 靠 `programs.nix-ld`（`modules/system/debug.nix`）跑预编译二进制；
  只有扩展报缺 `libgtk-3.so.0` 之类时才往 `nix-ld.libraries` 加，别整套倒进去。

## 4. 结构

```
hosts/Macmini/default.nix                系统主体：引导、网络、用户、系统包、GC
hosts/Macmini/hardware-configuration.nix 生成产物，禁止手改
modules/hardware/  mpfan                    风扇
modules/system/    server / debug / performance / sched / terminal
modules/services/  pipewire / flatpak / timer
modules/desktop/   desktop / remote / bilibili / bilimusic / ime
assets/wallpapers/ 壁纸原图（home/theme.nix 链接到 ~/.local/share/wallpapers）
pkgs/<name>/       自打包软件：只回答「怎么从上游产物变成 store 路径」
home/              default（唯一入口）/ packages / programs / shell / audio / xfce / theme / xdg / spotify / nvim / opencode
home/nvim/         nixCats 的 Lua 配置（普通 Neovim 目录结构）
.opencode/skills/  Agent skills（nixos-ops / nixos-audio / nixos-package）
justfile           任务入口：check / build / fmt / audio / desktop
docs/              repo-layout · audio-loudness · toolchain · desktop · neovim
```

挂载点只有两个：系统级 `hosts/Macmini/default.nix`，用户级 `home/default.nix`。
**新增 `modules/**/*.nix` 或 `home/*.nix` 必须在对应挂载点加 import，否则不会生效。**
`flake.nix` 还提供 `packages.{bilimusic,bilimusic-electron}` 与 `formatter`，
所以 `nix build .#<pkg>`、`nix fmt` 可直接用。
OpenCode 配置在 `home/opencode.nix`（`mutableSettings = true`）：模型/权限/MCP 改这里；
主题/session 在 TUI 里改，落到 `~/.config/opencode/cli.json`。
`PROJECT-CARDS.md` 已删除，工作约定就是上面的 R1–R9。

## 5. 改 → 求值 → 重建 → 复核

```bash
# 语法：必须带 --others，否则新文件（还没 git add）不会被检查
nix-instantiate --parse $(git ls-files --cached --others --exclude-standard '*.nix') >/dev/null

# 求值：只出 drvPath，确认 flake 能展开（最常用）
nix eval --raw .#nixosConfigurations.Macmini.config.system.build.toplevel.drvPath

# 真构建：慢，务必避开 21:45
nix build --no-link .#nixosConfigurations.Macmini.config.system.build.toplevel

# 自打包软件可以单独构建
nix build --no-link .#bilimusic .#bilimusic-electron

# 切换：由用户执行（就是别名 nu 的展开）
sudo nixos-rebuild switch --flake /home/qanix/nixos-macmini71#Macmini
```

也可以用 `just check` / `just build` / `just fmt` / `just audio` / `just desktop`，它们使用当前仓库路径。
**新建 `.nix` 文件必须先 `git add -N`（或 `git add`）**：flake 只看 Git 已跟踪文件，
否则求值会报 `Path '...' is not tracked by Git`。nixCats 的 `home/nvim/` 里的 Lua 文件也一样，
构建前必须 `git add home/nvim`。新增 flake input 后用 `nix flake lock` 补锁文件，
不要顺手 `nix flake update`（除非明确要前移所有输入）。

**别名只在交互式 shell 里存在。** 登录/交互 shell 是 fish；Agent 的 `shell` 工具固定为非交互 zsh
（OpenCode 配置里已写死），直接写 `nu`/`nev` 会 `command not found`；用完整命令，
或 `zsh -ic 'nev'`。别名把仓库路径写死为 `/home/qanix/nixos-macmini71`，在 worktree 里要改用
`--flake <worktree>#Macmini`。

`nixos-rebuild switch` 同时应用系统与 home-manager（flake 里没有独立的
`homeConfigurations`，不要跑 `home-manager switch`）。**它不会重启已在运行的 user
service**；改音频/桌面后要自己 `systemctl --user restart easyeffects`（`eer`），
XFCE 面板配置改完由 activation 执行 `xfce4-panel -r`，必要时重新登录。

重建后复核：

```bash
uname -r; nixos-version
getent passwd qanix | cut -d: -f7          # 应为 fish
sudo sshd -T | grep -Ei 'permitrootlogin|passwordauthentication|kbdinteractive'
loginctl show-user qanix -p Linger
systemctl --user is-active easyeffects
```

## 6. 别名与 shell

别名定义在 `home/shell.nix`，bash/zsh/fish 通用。

| | |
| --- | --- |
| 重建 | `nu` switch · `nt` test · `nb` boot · `nroll` 回滚 · `ngen` 列代次 |
| 求值 | `nev` drvPath · `ncheck` · `nfmt` · `nup` 更新 flake |
| 仓库 | `ncd` · `nst` · `ndiff` · `npush` |
| 音频 | `ees` 状态 · `eer` 重启 · `eel` 日志 · `eec` 链路 · `eev` 音量 · `eedb` 运行态 rc · `eep` preset · `sv` 流音量 · `svs` 流音量持久表 |
| 系统 | `zr` zram · `pw` powertop |

`nfmt` 会原地格式化整个仓库；别在无关改动上顺手跑。`nup` 会同时前移 nixpkgs/内核，
更新后先求值；Broadcom 已由谓词放行（见 §8）。`nh` 已安装（`nh os switch` / `nh clean`），
但 `nu` 仍是主入口；`nix-locate` / comma 由 `nix-index-database` 提供。
OpenCode 里可用 `nixos` MCP 查 nixpkgs / Home Manager 选项；不确定属性名时先用它。

## 7. 音频

USB DAC 是系统默认 sink；EasyEffects 用 `processAllOutputs` 接管所有输出，
虚拟 sink **不**设为默认。链路 `compressor#0 → autogain#0 → limiter#0`。
参数、实测数据、调参顺序全部在 `docs/audio-loudness.md`。

三个必须记住的坑：

1. **`~/.config/easyeffects/db/<plugin>rc` 优先于 preset 文件**。曾有 preset 写
   `bypass=false`、运行态却是 `bypass=true`，整条链直通。`home/audio.nix` 用
   `home.activation` 删掉这三个 rc，让 preset 成为唯一事实来源——所以 GUI 里的微调
   重建后会丢，要长期保留就写回 Nix。
2. **`ee_soe_*` 只在有活跃音频流时才存在**。空闲时 `wpctl status` 只有
   `ee_soe_output_level`/`ee_soe_spectrum`，这不是「插件没加载」。想静默验证：
   先把 sink 压到 `wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.02`，播一段静音 WAV 到
   `easyeffects_sink`，再 `pw-cli ls Node | grep ee_soe_`——应看到三个节点。测完把音量还原。
3. **WirePlumber 逐应用记住流音量**（`~/.local/state/wireplumber/stream-properties`），
   真正生效的是 `channelVolumes` 而不是 `volume`。bilibili 曾被存成 3.548（+11 dB），
   这是「起播巨响」的另一半原因，现已归一到 1.0。别关全局 `restore-props`。

本机没有 `pactl`，用 `wpctl` / `pavucontrol`；`pw-top` 看音频图负载。

## 8. 性能与功耗

`modules/system/performance.nix` 做低风险调整，`modules/system/sched.nix` 是默认关闭的
sched_ext 开关，桌面 DPMS 在 `home/xfce.nix`。三者可独立回滚。

| 项 | 配置 | 复核 |
| --- | --- | --- |
| zram swap | 16 GiB 的 25%，zstd，priority 100 | `zramctl`、`swapon --show` |
| zram sysctl | `swappiness=100`、`page-cluster=0`、`vfs_cache_pressure=50` | `sysctl -a \| grep vm.` |
| dirty 回写 | `dirty_ratio=10`、`dirty_background_ratio=3` | `sysctl vm.dirty_ratio vm.dirty_background_ratio` |
| ananicy | `ananicy-cpp` + CachyOS 规则（过滤 `Networking/ssh.rules`） | `ps -o pid,ni,comm -C sshd -C firefox -C xfwm4` |
| sched_ext | `my.performance.schedExt.enable` 默认 false | `scxctl get`、`/sys/kernel/sched_ext/state` |
| 启动菜单 | `boot.loader.timeout = 3` | 开机按方向键可停住菜单；留出选旧代次的窗口 |

- **ananicy 必须继续过滤 ssh 规则**，否则 `sshd` 被降 nice 16，影响远程管理。
  期望 `sshd`=0、`firefox`=−4、`xfwm4`=−12、`nix-daemon`=16。
- SATA ALPM 本机写不进去（`EOPNOTSUPP`/`EINVAL`），保持 `max_performance` 属预期，别再加 udev 规则。
- **屏幕常亮是刻意设定**：`home/xfce.nix` 里 `dpms-enabled = false`，机器当客厅显示器用，
  不要「顺手」把它打开。运行态核对：`xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/dpms-enabled`
  应为 `false`。
- CachyOS 只取 stock 内核能承载的部分（ananicy + dirty 比例）；换内核要重编 `broadcom_sta`，不采用。

功耗采样（RAPL 只是封装功耗，不含显示器）：

```bash
sudo powertop --time=30
sudo turbostat --summary --quiet --show PkgWatt,CorWatt,GFXWatt
sudo intel_gpu_top          # 看 Video 引擎，验证硬解
```

## 9. 已知坑

- **Broadcom BCM4360 Wi-Fi**：用 `broadcom_sta` 并 blacklist 开源驱动。它是 insecure 包，
  `hosts/Macmini/default.nix` 已用 `allowInsecurePredicate` 按包名
  `broadcom-sta` 永久放行，不再逐版本维护 `permittedInsecurePackages`；其他 insecure 包
  仍会被拒绝。Wi-Fi 由 iwd 后端 + NetworkManager 管理。
- **视频硬解**：Haswell 只有 H.264，H.265/VP9 走软解（见 `modules/desktop/bilibili.nix`）。
- **home-manager 文件冲突**：已有同名文件会被改名为 `*.backup`，先看 `.backup` 再决定去留。
- **stateVersion 保持 `26.05`**（system 与 home 都是），不要随 NixOS 版本号顺手改；
  它控制状态迁移假设，不是「系统版本」。有明确迁移需求时才动。
- **镜像**：`mirrors.enable` 会替换 substituter；下载 404/超时先看 `/etc/nix/nix.conf` 的
  `substituters`，必要时 `--option substituters https://cache.nixos.org`。
- **只留 5 代**：旧代次会被清理，回滚要趁早。
- **zram 不是磁盘 swap**：`swapon --show` 显示的是未压缩容量，真占用看 `zramctl` 的 DATA/COMPR。
- **sched_ext 是实验项**：2C/4T 上 `scx_bpfland` 不一定比 EEVDF 好。桌面卡顿或 SSH 异常先
  `sudo systemctl stop scx_loader`。
- **dlopen 的库 autoPatchelf 管不到**：Flutter 用裸文件名 dlopen `libsqlite3.so`，
  必须在 wrapper 里补 `LD_LIBRARY_PATH`（见 `pkgs/bilimusic/default.nix`）。
- **OpenCode 的 `~/.config/opencode/service.json` 可能含生成的密码**：不要读、不要提交；
  若启用 OpenCode web，用 `programs.opencode.web.environmentFile` 从 secret 文件注入。
- **桌面图标会因升级失效**：桌面上的 `.desktop` 是**用户文件的一份拷贝**，不是符号链接。
  若其 `Exec=` 写的是绝对 `/nix/store/...` 路径，升级后旧路径被 GC 删除，双击就**毫无反应**。
  `home/xdg.nix` 用 `xdg.desktopEntries` 提供稳定入口，`Exec=bilibili %u` 走 PATH。
  判断某个图标是否坏了：`grep '^Exec=' ~/桌面/<x>.desktop`，再看该路径 `ls` 是否存在。
- **Flatpak 是声明式的**：应用写在 `modules/services/flatpak.nix`；`uninstallUnmanaged = true`
  会在 activation 时清掉 GUI 里临时安装的应用。新应用必须改 Nix，不是 `flatpak install`。
- **nixCats 的文件必须先进 Git**：`home/nvim/` 里的 Lua 文件未 `git add` 时，flake 看不到，
  Neovim 会缺配置或插件；构建前先 `git add home/nvim`。
- **XFCE 面板/主题由 Nix 写**：运行态在 `xfconf`，但 GUI 里的改动在下一次 activation 会被覆盖；
  要长期保留就写回 `home/xfce.nix` / `home/theme.nix`。Docklike 的 `pinned` 默认值在
  `/etc/xdg/xfce4/panel/docklike.rc`，插件自己写 `~/.config/xfce4/panel/docklike-11.rc`。
  `pinned` 用去后缀 id（`firefox;bilibili;...`），带 `.desktop` 会退化成齿轮图标。
- **`xdg.desktopEntries` 当前不可用**：本仓库的 home-manager 仍向 nixpkgs 的
  `makeDesktopItem` 传已移除的 `extraConfig`，会在启用 `xdg.enable` 后求值失败。
  桌面入口改用 `xdg.dataFile."applications/*.desktop".text` 手写（见 `home/xdg.nix`）。
- **面板插件类型名**是 `share/xfce4/panel/plugins/<name>.desktop` 的文件名：
  clipman 是 `xfce4-clipman-plugin`，不是 `clipman`；actions 的 `items` 需要 `+` 前缀。
- **壁纸键依赖输出名**：当前是 `monitorHDMI-2`；换接口后要改 `home/theme.nix` 的键。

## 10. 回滚

```bash
# 交互式 shell；Agent 用等价的完整命令
nroll                                              # sudo nixos-rebuild switch --rollback
ngen                                               # nixos-rebuild list-generations
# 无法登录：重启，在 systemd-boot 菜单选旧代次启动
```

单项回滚：删掉 `performance.nix` 对应段落或 `home/xfce.nix` 的 DPMS 属性即可；
ananicy / sched_ext 可先 `sudo systemctl stop ananicy-cpp` / `scx_loader` 做运行态验证。
XFCE 面板坏了：`xfce4-panel -r`，仍不行就 `nroll`；fish 登录坏了：在 TTY 里
`chsh -s /run/current-system/sw/bin/zsh qanix`。

## 11. 推送与安全基线

GitHub 用仓库级 Deploy Key（`~/.ssh/github_qanix`，600，仅此仓库可写），机器上不存 token。

```bash
ssh -T git@github.com                              # Hi Qanixel/nixos-macmini71!
git -C /home/qanix/nixos-macmini71 push origin main   # 交互式 shell 里可写 npush
```

Deploy key 需在仓库 `Settings → Deploy keys` 勾上 **Allow write access**，否则 push 报 Permission denied。

家目录与 `~/.ssh` 保持 700，`authorized_keys` 600；`PermitRootLogin no`，密码登录留作后备。
提交前确认没有私钥、token 进仓库；`.gitignore` 已忽略 `result/`、`.direnv/`、`.nixos-test-history`。

## 12. 桌面、编辑器与远程

- **shell**：登录/交互是 fish（`programs.fish`），插件 grc / fzf-fish / forgit / autopair；
  zsh 保留给脚本和 Agent 的非交互 shell。Zellij 的 `default_shell` 是 fish。
- **Neovim**：nixCats-nvim，配置在 `home/nvim/`，插件/LSP 在 `home/nvim.nix`；详见
  `docs/neovim.md`。`EDITOR=nvim`。
- **XFCE**：Catppuccin Mocha + Mauve、Papirus-Dark、Bibata-Modern-Ice；顶部 36px 面板
  （Whisker + Docklike + 剪贴板 + 截图 + 通知 + 音量 + 托盘 + CPU + 时钟 + 会话 + 显示桌面）。
  详见 `docs/desktop.md`。
- **输入法**：fcitx5（`modules/desktop/ime.nix`），默认组含 `keyboard-us` + `pinyin`；
  `fcitx5-remote -t` 切换中英，`fcitx5-remote -s pinyin` 选拼音，`fcitx5-diagnose` 排查。
  用户 GUI 配置写到 `~/.config/fcitx5`，优先于生成的 `/etc/xdg/fcitx5/profile`。
- **剪贴板**：X11 用 `xclip` / `xsel`，`wl-copy` 在 XFCE 会话里不可用。Clipman 已自启，
  保留 50 条文本历史；Zellij 的 `copy_command` 也是 `xclip`。
- XFCE 快捷键：`Ctrl+Alt+T` 开 alacritty，`Super+Space` 开 whiskermenu；`just desktop`
  汇总 fcitx5、快捷键和 Clipman 状态。
- SSH 只允许 `qanix`（root 禁止）；客户端 agent 由 `gcr-ssh-agent` 提供，不要再开
  `programs.ssh.startAgent`。远程目录用 `sshfs`，长连接用 mosh。改 `AllowUsers` 后先
  `sshd -t` 再重建。
