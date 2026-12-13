_:

{
  # 1. 优化的 OpenSSH 配置
  services.openssh = {
    enable = true;
    # 只写与「模块 default / 上游内建默认」不同的值；放开类项显式保留以便审计。
    # UseDns / PasswordAuthentication / KbdInteractiveAuthentication 不改：
    # 模块 default 已是 false / true / true，删掉效果相同且意图写在这里。
    settings = {
      AllowTcpForwarding = true; # VS Code Remote-SSH / 端口转发
      AllowAgentForwarding = true;

      # 本机只给 qanix 远程登录；root 仍禁止。
      AllowUsers = [ "qanix" ];

      # 禁止 root 直接 SSH（模块 default 是 prohibit-password）；管理操作统一走 qanix + sudo
      PermitRootLogin = "no";

      # 限制暴力尝试，同时保留长连接。
      MaxAuthTries = 3;
      LoginGraceTime = 30;
      MaxStartups = "10:30:60";
      ClientAliveInterval = 60;
      ClientAliveCountMax = 3;
      TCPKeepAlive = true;
      StreamLocalBindUnlink = true;

      # 远程会话保留 locale，中文输入法与日志显示更正常。
      AcceptEnv = [
        "LANG"
        "LC_*"
      ];
    };
  };

  # 客户端 ssh-agent 已由桌面模块的 gcr-ssh-agent 提供；
  # 不要再开 programs.ssh.startAgent，两者会冲突。

  # 2. 启用 Mosh 支持移动端防断线
  programs.mosh.enable = true;

  # 3. SFTP 子系统由 OpenSSH 默认启用（sftp-server），无需额外配置。
  #    客户端可用：sftp / scp / rsync over ssh / VS Code Remote-SSH。
}
