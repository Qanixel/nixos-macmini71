<!-- deep-ptc:project-cards v1 next=R10,F1,Q1,T3 -->
# Project cards

> Maintained by Deep PTC in DeepSeek Harness: edit in a Deep PTC conversation, view 特点卡片 / Project cards.
> User-approved settings guide this project. Features and requirements are records that can be checked and corrected.

## Completed tasks / 已完成任务
<!-- card id=tasks kind=tasks rev=2 updated=2026-12-05T23:36:44.647Z -->

- **T1** [done] 接续上次绘画会话中未完成的任务 — 接续上次中断任务：完成第 39 代部署（NixOS 27.05/内核 6.18.66），compressor→autogain→limiter 链路经静音流验证三节点全部挂载，bilibili 流音量 152%→100% 修正，alias 与文档落地并推送 76a8978 (12/06)
- **T2** [done] 优化精简本项目面向 agent 的 md 文档 — 精简 agent 文档（总量 877→425 行，AGENTS.md 390→174 行）；建立项目设置卡片 c1（R1–R9，经用户批准）并推送 94f1d73 (12/06)


## 本项目的工作约定
<!-- card id=c1 kind=setting category=workflow rev=1 updated=2026-12-05T23:36:32.062Z -->

- **R1** 重建权：Agent 可编辑、nix eval、nix build、做运行态检查；nixos-rebuild switch 默认由用户执行，仅在当次对话明确授权后由 Agent 执行。
- **R2** 每次改动走「编辑 → nix-instantiate --parse 语法检查 → nev 求值 → 构建 → 用户 switch → 运行态复核」；不得跳过求值直接重建。
- **R3** 设备每天 21:45 自动关机、07:15 唤醒。长构建与部署要避开这个窗口，否则会被切断（已发生过一次）。
- **R4** 文档分工：AGENTS.md 只写「不知道就会出错」的操作事实；原理、方案对比与实测数据写 docs/，两边不重复。
- **R5** 文档精简取舍由 Agent 自行判断，关键事实可整合归纳，不必逐条保留；目标是明显更短、无重复、读一遍即可动手。
- **R6** 物理机正作为客厅音乐播放器使用，可能打扰家人：验证优先用静音流/链路检查，外放测试音需先征得同意。
- **R7** 分层规则：系统模块放 modules/<system|hardware|services|desktop>/，用户模块放 home/，自打包软件放 pkgs/ 且不 import 任何模块；挂载点只有 hosts/Macmini/default.nix 与 home/default.nix。
- **R8** 禁止手改 hosts/Macmini/hardware-configuration.nix；nixos-generate-config 的产物需手动覆盖到该路径。
- **R9** 提交前确认无私钥/token 进仓库；GitHub 用仓库级 Deploy Key，push 用 npush（git push origin main）。
