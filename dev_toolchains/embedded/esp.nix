# esp.nix：ESP32 devShell，pkgs 必须由 flake 传入（nixpkgs 25.11 + nixpkgs-esp overlay，
# esp-idf-full 依赖 python310），`nix develop esp.nix` 会失败。
{ pkgs, mkEmbeddedMcuShell }:

let
  embeddedPackages = import ../libs/embedded-packages.nix { inherit pkgs; };
in
mkEmbeddedMcuShell {
  inherit pkgs;
  name = "esp";
  packages = [ pkgs.esp-idf-full ] ++ embeddedPackages.esp;
  tools = [
    "idf.py (ESP-IDF framework)"
    "esptool / espflash / platformio (flashing)"
    "openocd / probe-rs / dfu-util (debug)"
    "cmake / ninja / pkg-config (build)"
    "clangd (LSP, VSCode C/C++ 补全)"
    "minicom / picocom / screen (serial)"
  ];
  versionCommands = [
    { name = "idf.py"; bin = "idf.py"; command = "idf.py --version"; }
    { name = "esptool.py"; bin = "esptool.py"; command = "esptool.py version"; }
    { name = "espflash"; bin = "espflash"; command = "espflash --version"; }
    { name = "pio"; bin = "pio"; command = "pio --version"; }
    { name = "cmake"; bin = "cmake"; command = "cmake --version"; }
    { name = "clangd"; bin = "clangd"; command = "clangd --version"; }
    { name = "openocd"; bin = "openocd"; command = "openocd --version"; }
  ];
  message = "ESP32 unified shell: ESP-IDF + flashing/serial/debug tools. Usage: idf.py create-project <name>; idf.py set-target esp32c3; idf.py build; idf.py flash monitor; or esptool.py --port /dev/ttyUSB0 write_flash 0x0 build/xxx.bin";
  # 写 .vscode/settings.json 是为修复扩展报错：~/.espressif/tools/eim_idf.json 缺失致激活中断。
  extraShellHook = ''
    # 仅 ESP-IDF 项目才配置，避免污染其他目录。
    if [ -f CMakeLists.txt ] && grep -q "tools/cmake/project.cmake" CMakeLists.txt 2>/dev/null; then
      python3 - "$IDF_PATH" <<'PY'
import json, pathlib, shutil, sys

if not (pathlib.Path("CMakeLists.txt").exists() or pathlib.Path(".vscode").exists()):
    sys.exit(0)

idf = sys.argv[1]
d = pathlib.Path(".vscode")
d.mkdir(exist_ok=True)
f = d / "settings.json"
data = json.loads(f.read_text()) if f.exists() else {}
data["esp-idf.espIdfPath"] = idf
data["esp-idf.toolsPath"] = idf + "/tools"
data["esp-idf.pythonBin"] = sys.executable
ocd = shutil.which("openocd")
if ocd:
    data["esp-idf.openocdPath"] = ocd
f.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
print("ESP-IDF VSCode 扩展路径已更新 → " + idf)
PY
    fi
  '';
}
