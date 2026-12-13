{ config, pkgs, ... }:

let
  inherit (pkgs) coreutils util-linux;

  wakeTime = "07:15";
  shutdownTime = "21:45:00";

  # 写 RTC 唤醒闹钟。关机与开机各调一次：
  #   - 关机前：把闹钟设到「次日 wakeTime」，保证断电后主板能自行加电；
  #   - 开机后：兜底再设一次（防止上次是断电/异常关机，没走关机钩子）。
  setRtcWake = pkgs.writeShellScript "set-rtc-wakeup" ''
    set -euo pipefail

    RTC_ALARM=/sys/class/rtc/rtc0/wakealarm
    WAKE_TIME="${wakeTime}"

    if [ ! -e "$RTC_ALARM" ]; then
      echo "set-rtc-wakeup: $RTC_ALARM 不存在，跳过（RTC 不支持电源唤醒？）"
      exit 0
    fi

    target=$(${coreutils}/bin/date -d "tomorrow $WAKE_TIME" +%s)

    # 先清旧闹钟（向 wakealarm 写 0 是内核约定的清除方式），再设新的
    echo 0 > "$RTC_ALARM" 2>/dev/null || true

    # -m no：只设闹钟，不做任何挂起动作。到点由 Apple EFI 的 scheduled
    # startup 自行加电（本机旧系统上长期验证有效）。
    ${util-linux}/bin/rtcwake -m no -t "$target"

    echo "set-rtc-wakeup: 已设为 $(${coreutils}/bin/date -d "@$target" '+%F %T')"
    echo "set-rtc-wakeup: 当前 wakealarm = $(cat "$RTC_ALARM")"
  '';
in
{
  systemd = {
    # ═══════════════ 1) 每日定点关机 ═══════════════
    services = {
      daily-shutdown = {
        description = "Daily automated shutdown (sets RTC wake alarm, then powers off)";
        serviceConfig = {
          Type = "oneshot";
          # 显式调用 setRtcWake 再关机：关机钩子只是兜底，这里才是主路径。
          ExecStart = pkgs.writeShellScript "daily-shutdown" ''
            set -euo pipefail
            "${setRtcWake}"
            exec ${config.systemd.package}/bin/systemctl poweroff --ignore-inhibitors
          '';
          SuccessExitStatus = "0 1";
        };
      };

      # ═══════════════ 2) 关机时兜底写闹钟 ═══════════════
      # 覆盖「手动关机 / 重启」等不经过 daily-shutdown 的场景。
      set-rtc-wakeup-at-shutdown = {
        description = "Set RTC wake alarm before shutdown";
        unitConfig = {
          # 关掉默认依赖，否则会被拉到 basic.target 之后，Before= 就失去意义
          DefaultDependencies = false;
          Before = [
            "shutdown.target"
            "reboot.target"
          ];
        };
        wantedBy = [ "shutdown.target" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = setRtcWake;
          RemainAfterExit = true;
          SuccessExitStatus = "0 1";
        };
      };

      # ═══════════════ 3) 开机后再写一次（兜底）═══════════════
      # 必须等时间同步，否则算出的 epoch 是错的。
      set-rtc-wakeup-at-boot = {
        description = "Set RTC wake alarm after boot (after time sync)";
        after = [ "time-sync.target" ];
        wantedBy = [ "multi-user.target" ];
        unitConfig.ConditionPathExists = "/sys/class/rtc/rtc0/wakealarm";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = setRtcWake;
          RemainAfterExit = true;
          SuccessExitStatus = "0 1";
        };
      };
    };

    timers.daily-shutdown = {
      description = "Trigger daily shutdown at ${shutdownTime}";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*-*-* ${shutdownTime}";
        Unit = "daily-shutdown.service";

        # ⚠️ 必须是 false。Persistent=true 的语义是「错过的触发点要在下次开机后
        #    补执行」——那样 07:15 开机后会立刻补跑 21:45 的关机任务，机器刚醒就关。
        #    （原模块写的是 true，属于真实缺陷，此处修正。）
        Persistent = false;

        AccuracySec = "1min";
        RandomizedDelaySec = 0;
        WakeSystem = false;
      };
    };
  };
}
