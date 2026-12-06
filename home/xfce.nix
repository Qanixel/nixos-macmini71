{ ... }:

{
  # 这台机器长期当客厅播放器/显示器使用：**屏幕保持常亮**，不进 DPMS 休眠。
  # 因此只能关掉 DPMS，不能把 sleep/off 调大——只要 dpms-enabled 为 true，
  # 到时仍会熄屏。
  xfconf.settings."xfce4-power-manager" = {
    "xfce4-power-manager/dpms-enabled" = false;
    # 显式写入超时值仅作记录：dpms-enabled=false 时它们不生效。
    "xfce4-power-manager/dpms-on-ac-sleep" = 0;
    "xfce4-power-manager/dpms-on-ac-off" = 0;
  };
}
