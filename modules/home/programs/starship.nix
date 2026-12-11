# starship.nix：Catppuccin Mocha 风格的 powerline 提示符。
# Nerd Font 图标必须写真 PUA 字符，starship 的 format 解析器不接受 \uXXXX。
{ lib, ... }:
{
  programs.starship = {
    enable = true;
    enableBashIntegration = true;

    settings = {
      palette = "catppuccin_mocha";

      palettes.catppuccin_mocha = {
        rosewater = "#f5e0dc";
        flamingo = "#f2cdcd";
        pink = "#f5c2e7";
        mauve = "#cba6f7";
        red = "#f38ba8";
        maroon = "#eba0ac";
        peach = "#fab387";
        yellow = "#f9e2af";
        green = "#a6e3a1";
        teal = "#94e2d5";
        sky = "#89dceb";
        sapphire = "#74c7ec";
        blue = "#89b4fa";
        lavender = "#b4befe";
        text = "#cdd6f4";
        subtext1 = "#bac2de";
        subtext0 = "#a6adc8";
        overlay2 = "#9399b2";
        overlay1 = "#7f849c";
        overlay0 = "#6c7086";
        surface2 = "#585b70";
        surface1 = "#45475a";
        surface0 = "#313244";
        base = "#1e1e2e";
        mantle = "#181825";
        crust = "#11111b";
      };

      # 用 concatStrings 拼成单行，避免 TOML 序列化把续行符转义
      format = lib.concatStrings [
        "[](red)"
        "$os"
        "$username"
        "[](bg:peach fg:red)"
        "$directory"
        "[](bg:yellow fg:peach)"
        "$git_branch"
        "$git_status"
        "[](fg:yellow bg:green)"
        "$c"
        "$rust"
        "$golang"
        "$nodejs"
        "$python"
        "[](fg:green bg:sapphire)"
        "$conda"
        "[](fg:sapphire bg:lavender)"
        "$time"
        "[ ](fg:lavender)"
        "$cmd_duration"
        "$line_break"
        "$character"
      ];

      os = {
        disabled = false;
        style = "bg:red fg:crust";
        symbols = {
          NixOS = builtins.fromJSON ''"\uF313"'';
          Linux = builtins.fromJSON ''"\uF17C"'';
        };
      };

      username = {
        show_always = true;
        style_user = "bg:red fg:crust";
        style_root = "bg:red fg:crust";
        format = "[ $user]($style)";
      };

      directory = {
        style = "bg:peach fg:crust";
        format = "[ $path ]($style)";
        truncation_length = 3;
        truncation_symbol = "…/";
        read_only = builtins.fromJSON ''"\uF023"'';
        read_only_style = "bold yellow";
        substitutions = {
          Documents = builtins.fromJSON ''"\uF0A0 "'';
          Downloads = builtins.fromJSON ''"\uF019 "'';
          Music = builtins.fromJSON ''"\uF025 "'';
          Pictures = builtins.fromJSON ''"\uF03E "'';
        };
      };

      git_branch = {
        style = "bg:yellow";
        format = "[[ $symbol $branch ](fg:crust bg:yellow)]($style)";
      };

      git_status = {
        style = "bg:yellow";
        format = "[[($all_status$ahead_behind )](fg:crust bg:yellow)]($style)";
      };

      python = {
        style = "bg:green";
        format = "[[ $symbol( $version) ](fg:crust bg:green)]($style)";
      };

      rust = {
        style = "bg:green";
        format = "[[ $symbol( $version) ](fg:crust bg:green)]($style)";
      };

      nodejs = {
        style = "bg:green";
        format = "[[ $symbol( $version) ](fg:crust bg:green)]($style)";
      };

      c = {
        style = "bg:green";
        format = "[[ $symbol( $version) ](fg:crust bg:green)]($style)";
      };

      golang = {
        style = "bg:green";
        format = "[[ $symbol( $version) ](fg:crust bg:green)]($style)";
      };

      conda = {
        style = "bg:sapphire";
        format = "[[ $symbol( $environment) ](fg:crust bg:sapphire)]($style)";
      };

      time = {
        disabled = false;
        time_format = "%R";
        style = "bg:lavender";
        format = "[[ 󰥔 $time ](fg:crust bg:lavender)]($style)";
      };

      cmd_duration = {
        style = "bg:lavender";
        format = "󰫆 in $duration ";
        min_time = 2000;
      };

      character = {
        success_symbol = "[❯](bold fg:green)";
        error_symbol = "[❯](bold fg:red)";
      };
    };
  };

  # 系统无 ~/.bashrc，用 hm 管理 bash 并加载 starship
  programs.bash = {
    enable = true;
    initExtra = "eval \"$(starship init bash)\"";
  };
}
