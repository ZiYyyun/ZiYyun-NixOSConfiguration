# thunderbird.nix：原生 Thunderbird，profile 与偏好声明在仓库；密码/OAuth token 不进仓库。
{ pkgs, ... }:
{
  programs.thunderbird = {
    enable = true;
    package = pkgs.thunderbird;

    profiles.main = {
      isDefault = true;
      settings = {
        # 跳过首次运行与账户创建向导
        "mailnews.start_page.override_url" = "about:blank";
        "app.shield.optoutstudies.enabled" = false;
        "datareporting.policy.dataSubmissionPolicyBypassNotification" = true;
      };
    };
  };
}
