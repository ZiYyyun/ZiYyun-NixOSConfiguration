# winapps/default.nix：Wine 打包的 Windows 应用集合。
{ callPackage }:

{
  feiq = callPackage ./feiq.nix { };
  redspider-student = callPackage ./redspider.nix { };
  luatools = callPackage ./luatools.nix { };
}
