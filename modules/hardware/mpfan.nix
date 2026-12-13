_:

{
  # Mac 专用风扇控制；applesmc / coretemp 由 services.mbpfan 模块自行加载。
  # 曲线按 Mac Mini 7,1 设定，可微调。
  services.mbpfan = {
    enable = true;

    settings.general = {
      min_fan_speed = 1800; # 最低转速（静音）
      max_fan_speed = 4500; # 最高转速
      low_temp = 55; # 低于此温度维持最低转速
      high_temp = 72; # 高于此温度开始全速
      max_temp = 86; # 临界温度
    };
  };
}
