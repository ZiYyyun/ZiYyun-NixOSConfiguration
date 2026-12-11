# qtcreator.nix：固化 Qt Creator（Flatpak）编辑器字体。
# 该 ini 还存最近文件等运行时状态，所以只做键级合并，其余内容保留。
{ pkgs, lib, ... }:
let
  # 想改字体/字号改这里
  textEditor = {
    FontFamily = "MiSans Semibold";
    # 默认没写过，给出与 2 倍屏匹配的值
    FontSize = "13";
  };

  iniPath = ".var/app/io.qt.QtCreator/config/QtProject/QtCreator.ini";
  section = "TextEditor";

  mergeScript = pkgs.writeText "qtcreator-merge-ini.py" ''
    # 只改 [TextEditor] 段的目标键，其余行（运行时状态）逐字节保留
    import os
    import sys

    path, section = sys.argv[1], sys.argv[2]
    pairs = dict(kv.split("=", 1) for kv in sys.argv[3:])
    head = f"[{section}]"

    lines = []
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            lines = fh.read().splitlines()

    out, in_section, seen = [], False, set()
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            # 离开目标段时补齐缺失的键
            if in_section:
                out.extend(f"{k}={v}" for k, v in pairs.items() if k not in seen)
            in_section = stripped == head
            if in_section:
                seen = set()
            out.append(line)
            continue
        if in_section:
            key = stripped.split("=", 1)[0].strip() if "=" in stripped else None
            if key in pairs:
                out.append(f"{key}={pairs[key]}")
                seen.add(key)
                continue
        out.append(line)

    if in_section:
        out.extend(f"{k}={v}" for k, v in pairs.items() if k not in seen)
    elif head not in [l.strip() for l in out]:
        out.extend([head, *[f"{k}={v}" for k, v in pairs.items()]])

    new = "\n".join(out) + "\n"
    old = "\n".join(lines) + "\n" if lines else ""
    if new == old:
        print(f"qtcreator: [{section}] 字体已是目标值，无需改动")
        sys.exit(0)

    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(new)
    os.replace(tmp, path)
    print(f"qtcreator: 已写入 [{section}] " + ", ".join(f"{k}={v}" for k, v in pairs.items()))
  '';
in
{
  home.activation.qtcreatorFont = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # 运行中会把内存配置写回磁盘，检测到进程就直接跳过
    if ${pkgs.procps}/bin/pgrep -x qtcreator >/dev/null 2>&1 \
       || ${pkgs.procps}/bin/pgrep -f "io.qt.QtCreator" >/dev/null 2>&1; then
      echo "qtcreator: 正在运行，跳过字体固化（退出后重新 switch 生效）" >&2
    else
      # 值必须单独加引号，字体名含空格会被 shell 拆开
      $DRY_RUN_CMD ${pkgs.python3}/bin/python3 ${mergeScript} \
        "$HOME/${iniPath}" ${section} ${lib.concatMapStringsSep " " (kv: "'${kv}'") (lib.mapAttrsToList (k: v: "${k}=${v}") textEditor)}
    fi
  '';
}
