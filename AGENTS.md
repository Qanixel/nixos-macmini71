# AGENTS.md — Macmini（Mac Mini 7,1）运维手册

面向接手这台机器的 Agent / 维护者。**只写「不知道就会出错」的事**；
原理、方案对比与实测数据在 `docs/`，需要时再读，不要在这里重复。

> 默认权限：Agent 可编辑、`nix eval`、`nix build`、做运行态检查；
> **`nixos-rebuild switch` 由用户执行**，除非当次对话明确授权。

## 1. 设备

| | |
| --- | --- |
| 硬件 / 系统 | Mac Mini 7,1（Haswell）/ NixOS 27.05 unstable，x86_64-linux |
| 主机 | `Macmini`，`192.168.1.132:22`，用户 `qanix`（wheel，sudo 免密） |
| 仓库 | 机器上 `/home/qanix/nixos-macmini71`；远端 `Qanixel/nixos-macmini71`（Deploy Key） |
| 引导 | systemd-boot，保留最近 5 代；`/boot` 为 vfat |
| 定时 | **每天 21:45 自动关机，07:15 RTC 唤醒**（`modules/services/timer.nix`） |

最后一行最容易踩：21:45 之后机器离线，长构建会被直接切断（曾因此在收尾阶段丢掉整次构建）。
跨夜的工作要么赶在 21:45 前结束，要么等次日 07:15 之后再开始。

## 2. 连接

`~/.ssh/config` 已配好别名（`HostName 192.168.1.132`、`User qanix`、`~/.ssh/id_ed25519`）。

```bash
ssh Macmini                                    # 公钥为主，密码登录保留为后备
scp x.nix Macmini:/home/qanix/nixos-macmini71/
```

- 回传文件别带 owner：`rsync -rlpt --no-owner --no-group`（普通用户无权 chown）。
- 断线不丢会话：`linger` + zellij，重连后 `zellij attach`。
- VS Code Remote-SSH 靠 `programs.nix-ld`（`modules/system/debug.nix`）跑预编译二进制；
  只有扩展报缺 `libgtk-3.so.0` 之类时才往 `nix-ld.libraries` 加，别整套倒进去。

## 3. 结构

```
hosts/Macmini/default.nix                系统主体：引导、网络、用户、系统包、GC
hosts/Macmini/hardware-configuration.nix 生成产物，禁止手改
modules/hardware/  mpfan                    风扇
modules/system/    server / debug / performance / sched / terminal
modules/services/  pipewire / flatpak / timer
modules/desktop/   desktop / remote / bilibili / bilimusic
pkgs/<name>/       自打包软件：只回答「怎么从上游产物变成 store 路径」
home/              default / packages / programs / shell / audio / xfce / spotify
docs/              repo-layout · audio-loudness · toolchain
```

挂载点只有两个：系统级 `hosts/Macmini/default.nix`，用户级 `home/default.nix`。
分层理由、为什么没有 `lib/` 和 `checks/`：见 `docs/repo-layout.md`。

## 4. 改 → 求值 → 重建 → 复核

```bash
nix-instantiate --parse $(git ls-files '*.nix') >/dev/null   # 语法
nev                                                          # 求值出 drvPath，确认 flake 能展开
nix build --no-link .#nixosConfigurations.Macmini.config.system.build.toplevel   # 真构建，慢
nu                                                            # = sudo nixos-rebuild switch，用户执行
```

重建后复核：

```bash
ssh -o BatchMode=yes Macmini 'uname -r; nixos-version'
sudo sshd -T | grep -Ei 'permitrootlogin|passwordauthentication|kbdinteractive'
loginctl show-user qanix -p Linger
systemctl --user is-active easyeffects
```

`nixos-rebuild switch` **不会**重启已在运行的 user service。改音频/桌面后要自己
`systemctl --user restart easyeffects`（`eer`），只重建看不出变化。

## 5. 别名（`home/shell.nix`，bash/zsh/fish 通用）

| | |
| --- | --- |
| 重建 | `nu` switch · `nt` test · `nb` boot · `nroll` 回滚 · `ngen` 列代次 |
| 求值 | `nev` drvPath · `ncheck` · `nfmt` · `nup` 更新 flake |
| 仓库 | `ncd` · `nst` · `ndiff` · `npush` |
| 音频 | `ees` 状态 · `eer` 重启 · `eel` 日志 · `eec` 链路 · `eev` 音量 · `eedb` 运行态 rc · `eep` preset · `sv` 流音量 · `svs` 流音量持久表 |
| 系统 | `zr` zram · `pw` powertop |

## 6. 音频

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

## 7. 性能与功耗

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

## 8. 已知坑

- **Broadcom BCM4360 Wi-Fi**：用 `broadcom_sta` 并 blacklist 开源驱动。它是 insecure 包，
  版本号钉在 `hosts/Macmini/default.nix` 的 `permittedInsecurePackages`；**升级内核后若求值报
  insecure 错误，把新版本号加进该列表**。Wi-Fi 由 iwd 后端 + NetworkManager 管理。
- **视频硬解**：Haswell 只有 H.264，H.265/VP9 走软解（见 `modules/desktop/bilibili.nix`）。
- **home-manager 文件冲突**：已有同名文件会被改名为 `*.backup`，先看 `.backup` 再决定去留。
- **镜像**：`mirrors.enable` 会替换 substituter；下载 404/超时先看 `/etc/nix/nix.conf` 的
  `substituters`，必要时 `--option substituters https://cache.nixos.org`。
- **只留 5 代**：旧代次会被清理，回滚要趁早。
- **zram 不是磁盘 swap**：`swapon --show` 显示的是未压缩容量，真占用看 `zramctl` 的 DATA/COMPR。
- **sched_ext 是实验项**：2C/4T 上 `scx_bpfland` 不一定比 EEVDF 好。桌面卡顿或 SSH 异常先
  `sudo systemctl stop scx_loader`。
- **dlopen 的库 autoPatchelf 管不到**：Flutter 用裸文件名 dlopen `libsqlite3.so`，
  必须在 wrapper 里补 `LD_LIBRARY_PATH`（见 `pkgs/bilimusic/default.nix`）。
- **桌面图标会因升级失效**：桌面上的 `.desktop` 是**用户文件的一份拷贝**，不是符号链接。
  若其 `Exec=` 写的是绝对 `/nix/store/...` 路径，升级后旧路径被 GC 删除，双击就**毫无反应**
  （既不报错也不启动）。本机 bilibili 图标正是这样坏掉过一次（指向 1.19.0-3，实际已到 1.20.0-2）。
  `home/xdg.nix` 用 `xdg.desktopEntries` 提供稳定入口，`Exec=bilibili %u` 走 PATH，
  随版本自动跟随。判断某个图标是否坏了：
  `grep '^Exec=' ~/桌面/<x>.desktop`，再看该路径 `ls` 是否存在。

## 9. 回滚

```bash
nroll                                              # 回到上一代
ngen                                               # 列出全部代次
# 无法登录：重启，在 systemd-boot 菜单选旧代次启动
```

单项回滚：删掉 `performance.nix` 对应段落或 `home/xfce.nix` 的 DPMS 属性即可；
ananicy / sched_ext 可先 `sudo systemctl stop ananicy-cpp` / `scx_loader` 做运行态验证。

## 10. 推送与安全基线

GitHub 用仓库级 Deploy Key（`~/.ssh/github_qanix`，600，仅此仓库可写），机器上不存 token。

```bash
ssh -T git@github.com                              # Hi Qanixel/nixos-macmini71!
npush                                              # git push origin main
```

Deploy key 需在仓库 `Settings → Deploy keys` 勾上 **Allow write access**，否则 push 报 Permission denied。

家目录与 `~/.ssh` 保持 700，`authorized_keys` 600；`PermitRootLogin no`，密码登录留作后备。
提交前确认没有私钥、token 进仓库；`.gitignore` 已忽略 `result/`、`.direnv/`、`.nixos-test-history`。
