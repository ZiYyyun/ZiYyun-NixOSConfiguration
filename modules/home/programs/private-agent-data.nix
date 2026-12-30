# 本地应用仍需读取明文凭据；仅收紧权限，不宣称数据库已加密。
{ lib, ... }:
{
  home.activation.privateAgentData = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    for dir in "$HOME/.cc-switch" "$HOME/.claude" "$HOME/.hermes"; do
      if [ -d "$dir" ] && [ ! -L "$dir" ]; then
        run find "$dir" -type d -exec chmod go-rwx {} +
        run find "$dir" -type f -exec chmod go-rwx {} +
      fi
    done
  '';
}
