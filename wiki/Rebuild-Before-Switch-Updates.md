# 更新包装模块

activation 在求值/构建后执行，无法让新配方进入同一次系统构建，因此在 PATH 的 nixos-rebuild 包装层更新。保留 system.build.nixos-rebuild 原生包供 re-exec，避免重复执行。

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

命令以仓库用户执行，argv 不经 eval；非零中止，成功才转交原始参数。匹配范围、首次部署和离线跳过见 [更新手册](Package-Updates.md)。接口不依赖厂商，可由其他 flake 导入。

社区参考：[nix-update](https://github.com/Mic92/nix-update) 更新常见包源/hash；本项目现用宿主下载 + prefetch-file，避免沙箱下载缺代理/超时控制。[nvfetcher](https://github.com/berberman/nvfetcher) 适合统一来源清单，但需迁移配方；[nh](https://github.com/nix-community/nh) 管构建/部署，不负责厂商版本发现。

`tests/test_custom_updates.py` 用临时 Git 仓库测精确恢复、dirty 保护、并发锁、批量失败继续、无暂存及更新先于 rebuild/失败中止。模块 package 构建与主机 toplevel 求值验证集成；联网与真实部署另测，待办归 TODO.md。
