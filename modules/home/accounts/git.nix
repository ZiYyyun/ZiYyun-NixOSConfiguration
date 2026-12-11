# git.nix：Git 身份与默认配置。
{ ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user.name = "ziyun";
      user.email = "1583931339@qq.com";
    };
  };
}
