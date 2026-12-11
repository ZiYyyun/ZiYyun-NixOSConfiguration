# fcitx5.nix：切换键改成 Windows 习惯（单独 Shift / Ctrl+Space 切换，Ctrl+Shift 轮换输入法）；
# 剪贴板历史触发键从默认 Ctrl+; 改为 Super+V。
# 必须写 [Hotkey/<键名>] 子段：平铺成 [Hotkey] 里的 EnumerateForwardKeys=... 会被静默丢弃。
{ pkgs, lib, ... }:
let
  # 每个键是可绑多个的列表，空列表 = 解绑（该子段会被删掉）
  hotkeys = {
    # 不用 AltTriggerKeys：它只在「由自己取消激活」时生效，且会一次触发两次切换
    TriggerKeys = [ "Shift_L" "Control+space" ];
    AltTriggerKeys = [ ];
    EnumerateForwardKeys = [ "Control+Shift_L" ];
    EnumerateBackwardKeys = [ "Control+Shift_R" ];
  };

  payload = pkgs.writeText "fcitx5-hotkeys.json" (builtins.toJSON hotkeys);

  mergeScript = pkgs.writeText "fcitx5-merge-ini.py" ''
    import json
    import os
    import sys

    path, payload_path = sys.argv[1], sys.argv[2]
    # List|Key 存在 [Hotkey/<选项>] 子段下
    wanted = {f"Hotkey/{k}": v for k, v in json.load(open(payload_path)).items()}

    lines = []
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            lines = fh.read().splitlines()

    def is_header(s):
        s = s.strip()
        return s.startswith("[") and s.endswith("]")

    out = []
    seen = set()
    skipping = False
    for line in lines:
        if is_header(line):
            name = line.strip()[1:-1]
            if name in wanted:
                # 重写整段，GUI 里加的额外项会被收回
                keys = wanted[name]
                if keys:
                    out.append(f"[{name}]")
                    out.extend(f"{i}={k}" for i, k in enumerate(keys))
                seen.add(name)
                skipping = True
                continue
            skipping = False
            out.append(line)
            continue
        if skipping:
            if line.strip():
                continue
            # 空行是段间分隔，保留并结束丢弃状态
            skipping = False
            out.append(line)
            continue
        out.append(line)

    # 原本没有的段补在末尾，与 fcitx5 自身排版一致
    for name, keys in wanted.items():
        if not keys or name in seen:
            continue
        if out and out[-1].strip():
            out.append("")
        out.append(f"[{name}]")
        out.extend(f"{i}={k}" for i, k in enumerate(keys))

    new = "\n".join(out) + "\n"
    old = "\n".join(lines) + "\n" if lines else ""
    if new == old:
        print("fcitx5: 快捷键已是目标值，无需改动")
        sys.exit(0)

    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(new)
    os.replace(tmp, path)
    print("fcitx5: 已写入 " + ", ".join(f"[{k}]={v}" for k, v in wanted.items()))
  '';

  # 剪贴板 addon 的 TriggerKey 是单值 Key（clipboard.conf 无段名），默认 Control+semicolon
  clipboardKey = "Super+v";
  setClipboardKey = pkgs.writeText "fcitx5-clipboard-key.py" ''
    import os
    import sys

    path, key, value = sys.argv[1], sys.argv[2], sys.argv[3]
    lines = []
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            lines = [l for l in fh.read().splitlines() if not l.strip().startswith(key + "=")]
    lines.append(f"{key}={value}")

    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    os.replace(tmp, path)
    print(f"fcitx5: {key}={value}")
  '';
in
{
  home.activation.fcitx5Hotkeys = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # fcitx5 运行中会回写内存态配置，跳过，下次登录生效
    if ${pkgs.procps}/bin/pgrep -x fcitx5 >/dev/null 2>&1; then
      echo "fcitx5: 正在运行，跳过快捷键固化（退出 fcitx5 后重新 switch 生效）" >&2
    else
      $DRY_RUN_CMD ${pkgs.python3}/bin/python3 ${mergeScript} \
        "$HOME/.config/fcitx5/config" ${payload}
    fi
  '';

  home.activation.fcitx5ClipboardKey = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if ${pkgs.procps}/bin/pgrep -x fcitx5 >/dev/null 2>&1; then
      echo "fcitx5: 正在运行，跳过剪贴板快捷键固化（退出 fcitx5 后重新 switch 生效）" >&2
    else
      $DRY_RUN_CMD ${pkgs.python3}/bin/python3 ${setClipboardKey} \
        "$HOME/.config/fcitx5/conf/clipboard.conf" TriggerKey ${clipboardKey}
    fi
  '';
}
