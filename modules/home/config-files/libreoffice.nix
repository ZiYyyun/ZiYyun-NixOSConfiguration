# libreoffice.nix：声明式 LibreOffice 外观与 UI（激活期增量合并 xcu）。
# 不能软链 registrymodifications.xcu：LO 退出时整体重写，链接会被替换并报 clobbered。
{ config, lib, pkgs, ... }:

let
  # path=配置节点，prop=项名，value=值（布尔写 "true"/"false"，枚举写字符串）
  settings = [
    {
      path = "/org.openoffice.Office.UI/ColorScheme";
      prop = "CurrentColorScheme";
      value = "COLOR_SCHEME_LIBREOFFICE_AUTOMATIC";
    }
    {
      path = "/org.openoffice.Office.Common/Appearance";
      prop = "LibreOfficeTheme";
      value = "1";
    }
    {
      path = "/org.openoffice.Office.Common/Appearance";
      prop = "UseOnlyWhiteDocBackground";
      value = "true";
    }
    {
      path = "/org.openoffice.Office.Common/Appearance";
      prop = "UseBmpForAppBack";
      value = "false";
    }
    {
      path = "/org.openoffice.Office.Common/Misc";
      prop = "SymbolStyle";
      value = "sifr_dark_svg";
    }
    # 用户界面 → 选项卡式工具栏（notebookbar.ui，类似 MS Office Ribbon）
    {
      path = "/org.openoffice.Office.UI.ToolbarMode";
      prop = "ActiveWriter";
      value = "notebookbar.ui";
    }
    {
      path = "/org.openoffice.Office.UI.ToolbarMode";
      prop = "ActiveCalc";
      value = "notebookbar.ui";
    }
    {
      path = "/org.openoffice.Office.UI.ToolbarMode";
      prop = "ActiveDraw";
      value = "notebookbar.ui";
    }
    {
      path = "/org.openoffice.Office.UI.ToolbarMode";
      prop = "ActiveImpress";
      value = "notebookbar.ui";
    }
  ];

  payload = pkgs.writeText "libreoffice-settings.json" (builtins.toJSON settings);

  # 行级合并：先删同 path+prop 的旧行，再插到 </oor:items> 前，不动其它条目
  mergeScript = pkgs.writeText "libreoffice-merge.py" ''
    import json, os, re, sys

    xcu_path, payload_path = sys.argv[1], sys.argv[2]
    items = json.load(open(payload_path))

    header = (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<oor:items xmlns:oor="http://openoffice.org/2001/registry" '
        'xmlns:xs="http://www.w3.org/2001/XMLSchema" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">\n'
    )
    footer = '</oor:items>\n'

    if os.path.exists(xcu_path):
        with open(xcu_path, encoding="utf-8") as fh:
            text = fh.read()
    else:
        os.makedirs(os.path.dirname(xcu_path), exist_ok=True)
        text = header + footer

    lines = text.splitlines(keepends=True)

    def esc(s):
        return s.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;")

    wanted = {(i["path"], i["prop"]) for i in items}
    kept = []
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("<item ") and any(
            ('oor:path="%s"' % p) in stripped and ('oor:name="%s"' % n) in stripped
            for p, n in wanted
        ):
            continue
        kept.append(line)

    new_lines = [
        '<item oor:path="%s"><prop oor:name="%s" oor:op="fuse"><value>%s</value></prop></item>\n'
        % (i["path"], i["prop"], esc(i["value"]))
        for i in items
    ]

    # 文件缺闭合标签时补一个
    out, inserted = [], False
    for line in kept:
        if line.strip() == "</oor:items>":
            out.extend(new_lines)
            out.append(line)
            inserted = True
        else:
            out.append(line)
    if not inserted:
        out.append(footer)

    tmp = xcu_path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write("".join(out))
    os.replace(tmp, xcu_path)
  '';
in
{
  home.activation.libreofficeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # LO 运行时会用内存态覆盖写入，跳过并提示
    if ${pkgs.procps}/bin/pgrep -x soffice.bin >/dev/null 2>&1; then
      echo "libreoffice: LibreOffice 正在运行，跳过配置合并（退出后重新 switch 生效）" >&2
    else
      $DRY_RUN_CMD ${pkgs.python3}/bin/python3 ${mergeScript} \
        "$HOME/.config/libreoffice/4/user/registrymodifications.xcu" ${payload}
    fi
  '';
}
