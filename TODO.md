### xfce桌面环境更改项目
- 更改了桌面环境的dpi (在外观设置里面)
- 更改了壁纸
- 更改了面板位置
- 更改了gtk主题
-

### 已完成
- easyeffect 响度平衡重做：compressor（向下）→ autogain → limiter，
  修复"运行态 bypass=true 导致链路直通"、起播剧增、安静段被过度抬升三个问题
  （有实测数据，见 docs/audio-loudness.md）
- EasyEffects 运行态 DB 缓存清理（home.activation，preset 成为唯一事实来源）
- 运维 alias（nu/nt/nb/nroll/nev/nst/eel/eec/eedb/sv 等，见 home/shell.nix）
- NixOS 26.11 → 27.05 升级（kernel 6.18.66），generation 39，音频链路复核正常
- bilibili 流音量从 152%（3.548）修正为 100%，起播巨响的另一半原因已消除
- bun（home-manager programs.bun，见 docs/toolchain.md）
- lazygit（home-manager programs.lazygit，别名 lg）
- 两个第三方 B 站客户端：bilimusic / bilimusic-electron（pkgs/ 自打包，不编译）

### Todo 项目
- vim 体验优化
- 配置文件进一步分体化
- onboard
- 更改鼠标大小
- kdeconnect
- 配置字体
- ~~把 ~/power-schedule.nix 收进仓库（modules/system/）或归档~~ → 已完成：有用的 RTC 机制并入 modules/services/timer.nix，原件归档到 ~/archived/
- 清理 ~/.cache/spotify（8.9 G）

### Useful Link

电台连接
http://radio.023520.xyz:8000/708090
