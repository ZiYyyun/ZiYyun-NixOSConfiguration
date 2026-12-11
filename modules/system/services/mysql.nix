# mysql.nix：本地 MySQL 8.4 服务端（练习用）；本机用户走 auth_socket，Workbench 需另建密码账号。
{ pkgs, lib, ... }:
{
  services.mysql = {
    enable = true;
    package = lib.mkDefault pkgs.mysql84;
    settings.mysqld = {
      # 只监听回环，别暴露到局域网
      bind-address = "127.0.0.1";
      port = 3306;
    };
    ensureUsers = [
      {
        name = "ziyun";
        ensurePermissions = {
          "*.*" = "ALL PRIVILEGES";
        };
      }
    ];
  };
}
