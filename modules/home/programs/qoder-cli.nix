# qoder-cli.nix：Qoder CN CLI 的 remote-control 用户服务（TUI 本体不需要自启）。
# 需先 qodercli login 一次，否则守护进程报 Not logged in 退出（on-failure 会自动重试）。
{ config, lib, pkgs, customPackages, ... }:
{
  systemd.user.services.qoder-remote-control = {
    Unit = {
      Description = "Qoder CLI CN remote-control daemon";
      After = [ "default.target" ];
    };
    Service = {
      ExecStart = "${customPackages.qoder-cli-cn}/bin/qoderclicn remote-control";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
