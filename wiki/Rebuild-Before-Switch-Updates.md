# Rebuild 求值前更新配方：设计与复用

## 社区工具的边界

- [nix-update](https://github.com/Mic92/nix-update)：直接更新 Nix 包的版本、源码与依赖哈希，支持 flake、GitHub/npm 等来源及构建验证。其哈希探测会走 nix 构建沙箱（无代理、无超时），大文件会卡死，故本项目仅在早期使用，现已改为宿主侧下载 + `nix store prefetch-file`。
- [nvfetcher](https://github.com/berberman/nvfetcher)：以 TOML 描述来源，结合 nvchecker 生成 `_sources/generated.nix` 等文件。适合未来统一源码清单；迁移现有配方和特殊厂商探测成本更大。
- [nh](https://github.com/nix-community/nh)：提供系统构建、差异展示与部署等入口；不能把更新 flake 输入视为更新任意厂商配方。
- 本仓库锁定 nixpkgs 的 `nixos-rebuild-ng` 在求值构建之后才激活系统。因此 activation 脚本修改配方无法进入同一次构建。

采用小型包装模块衔接成熟更新工具，无需另建仓库才能复用。模块作为本 flake 输出，
日后有独立维护需求时可以迁移，接口不依赖特定厂商。

## 可复用模块接口

```nix
{
  imports = [ inputs.ziyun.nixosModules.custom-update-rebuild ];
  programs.custom-update-rebuild = {
    enable = true;
    repository = "/home/user/config";
    user = "user";
    command = [ "bash" "update.sh" ];
    runtimeInputs = with pkgs; [ bash python3 curl git glib ];
  };
}
```

配置的更新命令以仓库用户运行，参数作为 argv 传递，不经过字符串 eval。
更新命令返回非零就停止，原生 rebuild 不运行；成功才转交原始参数。

模块只替换 PATH 里的 `nixos-rebuild`，保留 `system.build.nixos-rebuild` 原生包，
避免 rebuild 自举 re-exec 时重复执行更新。原生构建/切换仍由锁定 nixpkgs 维护。
仅拦截匹配本地仓库的显式 `switch --flake`，回滚、预构建产物和其他目标不联网更新。
首次安装前运行的是旧命令，需先部署包装入口；以后同一条常用 switch 命令才会触发更新。

## 验证方式

`tests/test_custom_updates.py` 在临时 Git 仓库验证失败恢复、dirty 文件保护、锁竞争、
批量失败继续处理、无自动暂存，以及子进程层面的更新先于 rebuild 和失败中止。
单元测试不访问上游、不切换系统；实际 API 与真实主机部署另行验证。

用模块 package 构建验证入口，用主机 toplevel 求值确认系统集成。网络与部署阶段的
待完成事项记录在 `TODO.md`，不混入技能正文。
