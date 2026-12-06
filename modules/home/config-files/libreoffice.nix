/**
 * File: libreoffice.nix
 * Description: Declarative LibreOffice options (Appearance + UI variant).
 *
 * 为什么不用 home.file 软链 registrymodifications.xcu：
 *   LibreOffice 退出时会把整个文件重写（recent files、窗口位置、首次运行标记
 *   等都在里面），软链到只读的 store 会导致它无法保存设置；而且它重写后会把
 *   链接替换成普通文件，下次 switch 必然报 "would be clobbered"。
 *
 * 采用激活期增量合并：只替换我们关心的那几个 <item>，其余条目原样保留，
 * 因此用户的其它设置不会被抹掉。LibreOffice 运行时写入的值会在下次 switch
 * 被声明值覆盖回仓库配置（声明式的正常代价）。
 *
 * 键名来源：libreoffice/share/registry/main.xcd
 *   /org.openoffice.Office.Common/Appearance  → LibreOfficeTheme、UseOnlyWhiteDocBackground、UseBmpForAppBack
 *   /org.openoffice.Office.Common/Misc        → SymbolStyle（图标主题）
 *   /org.openoffice.Office.UI/ColorScheme     → CurrentColorScheme（界面主题）
 *   /org.openoffice.Office.UI.ToolbarMode     → ActiveWriter/Calc/Draw/Impress（选项卡式=notebookbar.ui）
 */
{ config, lib, pkgs, ... }:

let
  # 声明式设置：path = 配置节点，prop = 项名，value = 值（按 LibreOffice 的
  # 文本序列化写入，布尔写 "true"/"false"，枚举写字符串，数字写数字文本）。
  settings = [
    # 外观 → LibreOffice 界面主题：自动
    {
      path = "/org.openoffice.Office.UI/ColorScheme";
      prop = "CurrentColorScheme";
      value = "COLOR_SCHEME_LIBREOFFICE_AUTOMATIC";
    }
    # 外观 → 启用应用程序主题
    {
      path = "/org.openoffice.Office.Common/Appearance";
      prop = "LibreOfficeTheme";
      value = "1";
    }
    # 外观 → 使用白色文档背景（勾选）
    {
      path = "/org.openoffice.Office.Common/Appearance";
      prop = "UseOnlyWhiteDocBackground";
      value = "true";
    }
    # 外观 → 将位图用于应用程序背景（不勾选）
    {
      path = "/org.openoffice.Office.Common/Appearance";
      prop = "UseBmpForAppBack";
      value = "false";
    }
    # 外观 → 图标：Sifr (SVG + dark)
    {
      path = "/org.openoffice.Office.Common/Misc";
      prop = "SymbolStyle";
      value = "sifr_dark_svg";
    }
    # 用户界面 → 选项卡式工具栏（notebookbar.ui，与 MS Office Ribbon 类似）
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

  # 行级合并：xcu 里每个 <item> 独占一行，先删掉同 path+prop 的旧行，再把新行
  # 插到 </oor:items> 之前。这样不会动到文件里其它条目（包括多 prop 的行）。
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

    # 插到闭合标签前；文件缺失闭合标签时补一个。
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
    # LibreOffice 正在运行时会用内存态覆盖我们的写入，跳过并提示。
    if ${pkgs.procps}/bin/pgrep -x soffice.bin >/dev/null 2>&1; then
      echo "libreoffice: LibreOffice 正在运行，跳过配置合并（退出后重新 switch 生效）" >&2
    else
      $DRY_RUN_CMD ${pkgs.python3}/bin/python3 ${mergeScript} \
        "$HOME/.config/libreoffice/4/user/registrymodifications.xcu" ${payload}
    fi
  '';
}
