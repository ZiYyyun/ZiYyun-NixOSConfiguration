# WPS 符号字体

WPS Flatpak 需要真实字体：Symbol、MT Extra、Wingdings、Wingdings 2、Wingdings 3、Webdings。
`packages/custom/source/wps-symbol-fonts` 固定字体文件来源 commit 和 SHA-256；不使用字体别名或 Noto 等替代。

Home Manager 将文件实体复制到 `~/.local/share/fonts/wps-symbols`。不能只链接 `/nix/store`，因为 Flatpak 沙箱可能无法访问链接目标。

验证必须在沙箱内检查实际 family 与文件路径：

```sh
flatpak run --command=fc-list com.wps.Office : family file
```

每个 family 必须真实存在；仅 `fc-match` 返回某个替代字体不代表修复。升级后重开 WPS；特定文档额外引用的字体需要逐一核对。

来源：[WPS 缺失字体文件集合](https://github.com/iykrichie/wps-office-19-missing-fonts-on-Linux)。
