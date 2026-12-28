# 部署构建时的配置快照，不依赖其他主机的仓库绝对路径。
{ ... }:
{
  xdg.configFile."niri/config.kdl".source = ../../../dotfiles/niri/config.kdl;
}
