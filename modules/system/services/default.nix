# services/default.nix：系统服务模块入口。
{ ... }:
{
  imports = [
    ./dbus.nix
    ./edge.nix
    ./input-method.nix
    ./linyaps.nix
    ./mysql.nix
    ./sddm.nix
    ./auto-update.nix
  ];
}
