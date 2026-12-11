# redspider.nix：红蜘蛛学生端（教师版加密狗安装包）用 Wine 打包。
# 该 InstallShield 包静默安装在内 Wine 下失败，改为构建时用 unshield 解 cab，直接从 store 绿色运行 REDAgent.exe。
# 安装包保留在 vendor/：官网只提供带版本号的免费版 zip（red_spider_v721785.zip），与本教师版不同且易失效。
{ pkgs, callPackage }:
let
  mkWineApp = callPackage ./wine-app.nix { };
in
mkWineApp {
  pname = "redspider-student";
  version = "teacher-2021";
  src = ./vendor/redspider-teacher;
  extraNativeBuildInputs = [ pkgs.unshield ];
  preInstall = ''
    mkdir -p /build/unshield-out
    unshield -d /build/unshield-out x "$PWD/data1.cab" >/dev/null
    mkdir -p "$out/lib/redspider-student/app"
    for d in CompoClient CompoClientLibrary CompoShared CompoSystemShared \
             CompoTutor CompoRedMirror CompoNetDogCommon; do
      if [ -d "/build/unshield-out/$d" ]; then
        cp -r "/build/unshield-out/$d/." "$out/lib/redspider-student/app/"
      fi
    done
    chmod -R u+w "$out/lib/redspider-student/app"
  '';
  mode = "extract";
  mainExe = "app/REDAgent.exe";
  # 广播窗口在原生 Wayland 驱动下无法点击/拖动，强制 X11(XWayland) 修复。
  forceX11 = true;
  desktopName = "红蜘蛛学生端";
  description = "红蜘蛛多媒体网络教室 学生端（教师版，加密狗授权）";
  categories = "Education";
}
