{ pkgs, ... }:

{
  # kitty 客户端自带 terminfo，但远程 SSH 到本机时，本机也要能识别 TERM=xterm-kitty，
  # 否则 vim/tmux 等会报「unknown terminal」。只有 terminfo 数据，没有 kitty 本体，成本极低。
  environment.systemPackages = [ pkgs.kitty.terminfo ];
}
