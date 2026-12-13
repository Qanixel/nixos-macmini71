_:

{
  # OpenSSH：只写与模块默认不同的值；放开类项显式保留以便审计。
  # 模块默认已是 UseDns=false / PasswordAuthentication=true / KbdInteractiveAuthentication=true，
  # 故不重复声明这三项。
  services.openssh = {
    enable = true;
    settings = {
      AllowTcpForwarding = true; # VS Code Remote-SSH / 端口转发
      AllowAgentForwarding = true;

      # 只给 qanix 远程登录；root 禁止（模块默认是 prohibit-password）。
      AllowUsers = [ "qanix" ];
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

  # 客户端 ssh-agent 由桌面模块的 gcr-ssh-agent 提供；不要再开 programs.ssh.startAgent，会冲突。

  # Mosh：移动端防断线。sftp/scp/rsync over ssh 由 OpenSSH 默认提供。
  programs.mosh.enable = true;
}
