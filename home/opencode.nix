{
  pkgs,
  lib,
  ...
}:

let
  # OpenCode 2 的权限规则是三元组，最后匹配的规则生效。
  # 用函数生成规则，避免几十条重复的 attrset。
  rule = action: resource: effect: { inherit action resource effect; };
  shellRules = effect: map (resource: rule "shell" resource effect);
in
{
  # 集中声明 MCP 服务器，再由 OpenCode 的 enableMcpIntegration 合并进配置。
  # nixos：查询 nixpkgs / NixOS / Home Manager 的包与选项，减少凭记忆猜属性名。
  # context7：查询第三方库的最新文档。
  programs.mcp = {
    enable = true;
    servers = {
      nixos.command = lib.getExe pkgs.mcp-nixos;
      context7.url = "https://mcp.context7.com/mcp";
    };
  };

  programs.opencode = {
    enable = true;

    # OpenCode 2 会自己改写 ~/.config/opencode/cli.json（主题、session 等）。
    # 开启后，Nix 声明写到 home-manager.json，由 OPENCODE_CONFIG 加载，
    # 不跟应用抢 cli.json；主题/session 继续在 TUI 里改。
    mutableSettings = true;

    enableMcpIntegration = true;

    # 构建时用 OpenCode 自带的 JSON Schema 校验生成的配置，
    # 避免写出 schema 不认识的字段。
    validateFiles.config = true;

    # 让 OpenCode 启动时也能找到这些工具，不依赖外部 shell 的 PATH。
    extraPackages = with pkgs; [
      nh
      nvd
      nix-init
      nix-update
      nix-search-tv
      nix-du
      ast-grep
      fd
      just
      mcp-nixos
    ];

    settings = {
      # Nix 管版本，关闭应用内更新提示与自动分享。
      update = "disable";
      share = "disabled";

      # 固定 Agent 的 shell 为 zsh：第二段把登录 shell 改成 fish 后，
      # shell 工具仍按 zsh 语法执行，不会被交互 shell 的变化带偏。
      shell = "${pkgs.zsh}/bin/zsh";

      # 权限模型：最后匹配的规则生效。
      # 读/搜索/网页/MCP/子代理默认放行；仓库内编辑放行；
      # 只有删除、权限、网络、安装、sudo 等破坏性操作才询问。
      permissions =
        # 1) 只读与探索类动作全部放行
        map (action: rule action "*" "allow") [
          "read"
          "glob"
          "grep"
          "webfetch"
          "websearch"
          "question"
          "skill"
          "subagent"
          "execute"
          "nixos_*"
          "context7_*"
          "opencode_*"
        ]
        # 2) 仓库内编辑与仓库外目录访问不再逐次询问
        ++ [
          (rule "edit" "*" "allow")
          (rule "external_directory" "*" "allow")
          # shell 默认仍询问，下面用白名单覆盖
          (rule "shell" "*" "ask")
        ]
        # 3) 日常只读检查、构建、git 查询
        ++ shellRules "allow" [
          "git *"
          "nix *"
          "just *"
          "nix-instantiate *"
          "nixfmt *"
          "deadnix *"
          "statix *"
          "nixos-rebuild list-generations"
          "nixos-rebuild dry-build *"
          "nixos-rebuild dry-activate *"

          "ls *"
          "cat *"
          "head *"
          "tail *"
          "wc *"
          "stat *"
          "file *"
          "readlink *"
          "realpath *"
          "tree *"
          "du *"
          "df *"
          "free *"
          "rg *"
          "fd *"
          "grep *"
          "jq *"
          "yq *"
          "sed -n *"
          "sort *"
          "uniq *"
          "cut *"
          "tr *"
          "diff *"
          "cmp *"
          "nl *"
          "find *"
          "echo *"
          "printf *"
          "date *"
          "true"
          "false"
          "test *"
          "set *"

          "systemctl status *"
          "systemctl show *"
          "systemctl list-*"
          "systemctl is-*"
          "systemctl --failed"
          "systemctl --user status *"
          "systemctl --user list-*"
          "systemctl --user is-*"
          "systemctl --user --failed"
          "systemctl cat *"
          "systemctl --user cat *"
          "systemctl --user restart easyeffects"
          "journalctl *"
          "loginctl show-*"
          "loginctl list-*"
          "timedatectl *"
          "dmesg *"
          "wpctl *"
          "pw-cli *"
          "pw-top *"
          "xfconf-query *"
          "fc-list *"
          "fc-match *"
          "sensors *"
          "zramctl *"
          "swapon *"
          "lscpu *"
          "lsblk *"
          "findmnt *"
          "ps *"
          "pgrep *"
          "pstree *"
          "ss *"
          "ip *"
          "nmcli *"
          "ping *"
          "mtr *"
          "dig *"
          "nslookup *"

          "nix path-info *"
          "nix why-depends *"
          "nix-store --query *"
          "nix flake show *"
          "nix flake metadata *"
          "nix flake check *"
          "nix flake lock *"
          "flatpak list *"
          "flatpak info *"
          "flatpak remote-list *"
          "flatpak remotes *"
          "flatpak search *"

          "sudo sshd -T"
          "sudo bootctl list"
          "sudo nft list *"
          "sudo systemctl status *"
          "sudo journalctl *"
          "sudo dmesg *"
          "sudo nixos-rebuild list-generations"

          "xfce4-panel -r"
          "xfdesktop --reload"

          "opencode service status"
          "opencode service restart"
          "opencode --version"
          "opencode api get *"

          "mkdir -p *"
          "touch *"
        ]
        # 4) 需要确认的破坏性/特权/网络操作
        ++ shellRules "ask" [
          "nix flake update *"
          "nix flake lock --update-input *"
          "sudo nixos-rebuild switch *"
          "sudo nixos-rebuild test *"
          "sudo nixos-rebuild boot *"
          "flatpak uninstall *"
          "flatpak install *"
          "flatpak update *"
          "rm *"
          "mv *"
          "cp *"
          "ln *"
          "chmod *"
          "chown *"
          "tee *"
          "dd *"
          "truncate *"
          "sed -i *"
          "perl -i *"
          "curl *"
          "wget *"
          "ssh *"
          "scp *"
          "rsync *"
          "reboot"
          "shutdown *"
          "poweroff"
        ]
        # 5) 不可逆操作直接拒绝
        ++ shellRules "deny" [
          "git push *"
          "git * push *"
          "git reset --hard *"
          "git * reset --hard *"
          "git clean *"
          "git * clean *"
          "nix-collect-garbage *"
          "nix store gc *"
          "nix-store --delete *"
          "nix-store --gc *"
          "rm -rf /"
          "rm -rf /*"
          "rm -rf /nix/store*"
          "chmod -R 777 /*"
          "find * -delete*"
          "find * -exec*"
        ]
        # 用户明确允许的 git 写操作：放在 deny 之后，最后匹配生效。
        ++ shellRules "allow" [
          "git push *"
          "git * push *"
        ]
        # 6) 敏感文件的读/写
        ++ [
          (rule "read" "*.env" "deny")
          (rule "read" "*.env.*" "deny")
          (rule "read" "*.key" "deny")
          (rule "read" "*.pem" "deny")
          (rule "read" "*.age" "deny")
          (rule "read" "*service.json" "deny")
          (rule "read" "$HOME/.ssh/*" "deny")
          (rule "read" "/etc/shadow*" "deny")
          (rule "read" "/etc/ssh/ssh_host_*" "deny")
          (rule "read" "/proc/*/environ" "deny")
          (rule "read" "*.env.example" "allow")

          (rule "edit" "*.env" "deny")
          (rule "edit" "*.env.*" "deny")
          (rule "edit" "*.key" "deny")
          (rule "edit" "*.pem" "deny")
          (rule "edit" "*.age" "deny")
          (rule "edit" "*service.json" "deny")
          (rule "edit" "$HOME/.ssh/*" "deny")
          (rule "edit" "$HOME/.config/*" "ask")
          (rule "edit" "$HOME/.local/*" "ask")
          (rule "edit" "/etc/*" "ask")
          (rule "edit" "/boot/*" "ask")
          (rule "edit" "/nix/store/*" "deny")
          (rule "edit" "*.env.example" "allow")
        ];
    };

    # 全局上下文写入 ~/.config/opencode/AGENTS.md。
    # 仓库内的 AGENTS.md 仍然优先，这里只放跨项目的 NixOS 基线。
    context = ''
      # NixOS 全局规则

      - 本机是 NixOS；优先修改 /home/qanix/nixos-macmini71 里的 Nix 文件，不用命令式安装。
      - 在仓库内先读 AGENTS.md（工作约定 R1–R9 在开头）；项目规则优先于本段。
      - 用户意图不明确时先问，不要猜着改。
      - 未经明确要求，不运行 nixos-rebuild switch、nix flake update、git push 或 GC。
      - 不声称未运行的检查通过。
    '';
  };
}
