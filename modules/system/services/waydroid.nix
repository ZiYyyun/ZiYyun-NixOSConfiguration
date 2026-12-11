# waydroid.nix：全声明式 WayDroid，镜像与 libndk 翻译层都进 store。
# 镜像走清华 archlinuxcn 保证国内速度；升级时换 url 与 sha256 即可。
{ config, lib, pkgs, ... }:
let
  cfg = config.services.waydroid;

  # 内含 system.img + vendor.img
  imagePkg = pkgs.fetchurl {
    url = "https://mirrors.tuna.tsinghua.edu.cn/archlinuxcn/x86_64/waydroid-image-gapps-20.0_20260403-1-x86_64.pkg.tar.zst";
    sha256 = "sha256-0DE8Vcsp7spDIMobP1nhKThp8gI9cYocMqll9xi0wck=";
  };

  # 解压出 system.img / vendor.img
  images = pkgs.stdenv.mkDerivation {
    pname = "waydroid-images-gapps";
    version = "20.0-20260403";
    src = imagePkg;
    nativeBuildInputs = [ pkgs.zstd pkgs.gnutar ];
    installPhase = ''
      mkdir -p $out
      tar --zstd -xOf $src usr/share/waydroid-extra/images/system.img > $out/system.img
      tar --zstd -xOf $src usr/share/waydroid-extra/images/vendor.img > $out/vendor.img
      chmod 0644 $out/system.img $out/vendor.img
    '';
  };

  # libndk ARM→x86 翻译层，缺了 arm64-only APK 报 INSTALL_FAILED_NO_MATCHING_ABIS。
  # 来源与流程参照 waydroid_script 的 stuff/ndk.py。
  libndk = pkgs.fetchzip {
    url = "https://github.com/supremegamers/vendor_google_proprietary_ndk_translation-prebuilt/archive/68734c52556d3d7a6db34c603dd9276915c29f2f.zip";
    sha256 = "sha256-hYpCOuyL/XkjONU7KfE6CU+14jbSzp9JBc8NmET6jXw=";
    stripRoot = true;
  };

  # 写入 waydroid.cfg 的 [properties] 段；multi_windows 启用桌面窗口集成
  libndkProps = pkgs.writeText "waydroid-libndk-props.ini" ''
    ro.product.cpu.abilist = x86_64,x86,arm64-v8a,armeabi-v7a,armeabi
    ro.product.cpu.abilist32 = x86,armeabi-v7a,armeabi
    ro.product.cpu.abilist64 = x86_64,arm64-v8a
    ro.dalvik.vm.native.bridge = libndk_translation.so
    ro.enable.native.bridge.exec = 1
    ro.vendor.enable.native.bridge.exec = 1
    ro.vendor.enable.native.bridge.exec64 = 1
    ro.ndk_translation.version = 0.2.3
    ro.dalvik.vm.isa.arm = x86
    ro.dalvik.vm.isa.arm64 = x86_64
    persist.waydroid.multi_windows = true
  '';

  # 幂等初始化：init → 铺 libndk → 合并属性 → 再 init 生成 base.prop → 建 Vulkan whiteout。
  # whiteout 必须放在所有 init 之后：init 会 remove_overlay() 清空 overlay_rw。
  initScript = pkgs.writeShellScript "waydroid-init-declarative" ''
    set -e
    waydroid_bin="${config.virtualisation.waydroid.package}/bin/waydroid"
    overlay=/var/lib/waydroid/overlay/system
    cfg_file=/var/lib/waydroid/waydroid.cfg

    # 提前建 cfg，避免 sed 对不存在的文件报错
    if [ ! -f "$cfg_file" ]; then
      mkdir -p "$(dirname "$cfg_file")"
      printf '[waydroid]\n[properties]\n' > "$cfg_file"
    fi

    # 先删残留的重复行再插入：ConfigParser strict 模式遇重复 option 会报错退出
    ${pkgs.gnused}/bin/sed -i -E '/^(ro\.(product\.cpu\.abilist|dalvik\.vm\.native\.bridge|enable\.native\.bridge\.exec|vendor\.enable\.native\.bridge\.exec|ndk_translation\.version|dalvik\.vm\.isa\.arm)|persist\.waydroid\.multi_windows)[^=]*=/d' "$cfg_file"
    ${pkgs.gnused}/bin/sed -i '/^\[properties\]$/r ${libndkProps}' "$cfg_file"

    "$waydroid_bin" init -s GAPPS

    # --no-preserve=mode 去掉 store 只读位，之后统一 chmod
    mkdir -p "$overlay"
    cp -r --no-preserve=mode ${libndk}/prebuilts/* "$overlay"/
    find "$overlay" -type d -exec chmod 755 {} +
    find "$overlay" -type f -exec chmod 644 {} +
    chmod 755 "$overlay"/bin/arm "$overlay"/bin/arm64 \
      "$overlay"/bin/ndk_translation_program_runner_binfmt_misc*

    # 属性只在 init 时合并，所以再跑一次
    "$waydroid_bin" init -s GAPPS

    # 禁用 vendor 硬件 Vulkan：ARM 应用经翻译层调 vkCreateSwapchainKHR 时
    # AHardwareBuffer_getNativeHandle 空指针崩溃，whiteout 后回退 GLES（保留软件渲染）。
    vd_up=/var/lib/waydroid/overlay_rw/vendor
    for f in vulkan.intel.so vulkan.intel_hasvk.so vulkan.radeon.so vulkan.virtio.so; do
      for d in lib64/hw lib/hw; do
        mkdir -p "$vd_up/$d"
        t="$vd_up/$d/$f"
        rm -f "$t"
        touch "$t"
        ${pkgs.attr}/bin/setfattr -n trusted.overlay.whiteout -v y "$t"
      done
    done
  '';
in
{
  options.services.waydroid = {
    enable = lib.mkEnableOption "Waydroid with declaratively provisioned GAPPS images";
  };

  config = lib.mkIf cfg.enable {
    virtualisation.waydroid.enable = true;

    # 必须用 nftables 变体：本机内核未编译 ip_tables，waydroid-net.sh 调 iptables-legacy 失败，容器网络起不来。
    virtualisation.waydroid.package = pkgs.waydroid-nftables;

    # 图形管理器 + adb 调试工具
    environment.systemPackages = with pkgs; [
      waydroid-helper
      android-tools
    ];

    # init 只认 /usr/share 或 /etc 下的预装镜像路径，否则当成未初始化去走 OTA 下载。
    systemd.tmpfiles.rules = [
      "L+ /usr/share/waydroid-extra/images/system.img - - - - ${images}/system.img"
      "L+ /usr/share/waydroid-extra/images/vendor.img - - - - ${images}/vendor.img"
    ];

    # 镜像已在预装路径，init 跳过 OTA 下载，本地秒完成。
    systemd.services.waydroid-init = {
      description = "Waydroid initializer (declarative images + libndk)";
      wantedBy = [ "multi-user.target" ];
      after = [ "systemd-tmpfiles-setup.service" ];
      requires = [ "systemd-tmpfiles-setup.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${initScript}";
        # 幂等，重复运行无害
      };
    };

    # 必须在 init 之后启动，否则 overlay 已挂载、whiteout 不生效。
    systemd.services.waydroid-container = {
      after = [ "waydroid-init.service" ];
      requires = [ "waydroid-init.service" ];
    };
  };
}
