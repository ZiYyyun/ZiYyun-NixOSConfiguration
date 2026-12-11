# edge.nix：Edge 扩展声明式复现。策略只从 /etc/opt/edge/policies/managed/ 读，
# ExtensionSettings 可按 ID 从 Edge Add-ons 商店强制安装。
{ ... }:

let
  # 商店 CRX 更新地址（所有扩展同源）
  edgeStoreUrl = "https://edge.microsoft.com/extensionwebstorebase/v1/crx";

  # 要复现的扩展：ID -> 名称
  extensions = {
    "alhnbdjjbokpmilgemopoomnldpejihb" = "GitHub加速";
    "ameobllgfelffdengghkfoeagpohnhjk" = "Download Master";
    "eeebhkdldehjoidiochkpdpbeefdkill" = "LuLu Translate";
    "eigdjhmgnaaeaonimdklocfekkaanfme" = "Obsidian Web Clipper";
    "odlomjlbamekndcpllcnffbgeohgkmjh" = "ChatGPT";
    "okdacpiidbbphpjpfmecjjhicomjdeie" = "360 Internet Protection";
    "oohmdefbjalncfplafanlagojlakmjci" = "cat-catch";
  };

  extensionSettings = builtins.mapAttrs (id: _name: {
    installation_mode = "force_installed";
    external_update_url = edgeStoreUrl;
  }) extensions;

in
{
  environment.etc."opt/edge/policies/managed/extensions.json".text =
    builtins.toJSON { ExtensionSettings = extensionSettings; };
}
