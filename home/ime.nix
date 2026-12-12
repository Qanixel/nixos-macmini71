{ lib, pkgs, ... }:

{
  # rime-ice 包提供 schema/词典；这里只放用户级补丁，把雾凇设为唯一方案。
  # 文件在 ~/.local/share/fcitx5/rime，Rime 会在这里写 build/，所以用文件链接而不是目录链接。
  xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
    patch:
      __include: rime_ice_suggestion:/
      schema_list:
        - schema: rime_ice
      menu/page_size: 7
  '';

  # 旧 profile 可能把 DefaultIM 固定成 pinyin，会覆盖 /etc/xdg 的新默认值。
  # 只迁移一次并留备份；之后用户在 GUI 里改回别的方案不会被反复覆盖。
  home.activation.fcitx5RimeProfile = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    profile="$HOME/.config/fcitx5/profile"
    marker="$HOME/.config/fcitx5/.rime-migrated"
    if [ -f "$profile" ] && [ ! -e "$marker" ]; then
      if ${pkgs.gnugrep}/bin/grep -q '^DefaultIM=pinyin$' "$profile"; then
        run cp -f "$profile" "$profile.before-rime"
        run ${pkgs.gnused}/bin/sed -i \
          -e 's/^DefaultIM=pinyin$/DefaultIM=rime/' \
          -e 's/^Name=pinyin$/Name=rime/' \
          "$profile"
      fi
      run touch "$marker"
    fi

    # 正在运行的 fcitx5 仍持有旧 profile；重载一次，避免退出时把 pinyin 写回。
    if ${pkgs.procps}/bin/pgrep -u "$USER" -x fcitx5 >/dev/null 2>&1; then
      /run/current-system/sw/bin/fcitx5-remote -r >/dev/null 2>&1 || true
    fi
  '';
}
