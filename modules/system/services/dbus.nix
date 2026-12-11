# dbus.nix：用参考实现 dbus。dbus-broker 在桌面会话活跃时热切换可能 reload 失败。
{ ... }:
{
  services.dbus.implementation = "dbus";
}
