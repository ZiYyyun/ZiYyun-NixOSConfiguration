-- WezTerm 配置。仓库里 dotfiles/wezterm/wezterm.lua 通过 out-of-store 符号链接
-- 接到 ~/.config/wezterm/wezterm.lua（见 modules/home/config-files/wezterm.nix），
-- 改这里立即生效，不需要 rebuild。
local wezterm = require('wezterm')
local config = wezterm.config_builder()

-- GNOME/ Mutter Wayland 下 winit 客户端拿不到服务端装饰：窗口没有标题栏，
-- 也拖不动、调不了大小（WezTerm 的 window_decorations 在 Wayland 被忽略）。
-- 走 XWayland 后 Mutter 会给 X11 窗口补标题栏和边框，拖动/缩放都正常。
config.enable_wayland = false
config.window_decorations = 'TITLE | RESIZE'

-- 本机是 2880x1800 @ 2 倍缩放：字号收一点，初始窗口开大，
-- 免得 fastfetch 那种宽输出被右侧裁掉。
-- fallback 里带一个等宽 CJK 字体，中文/emoji 不会退化成方块。
config.font = wezterm.font_with_fallback({
  { family = 'JetBrainsMono Nerd Font', weight = 'Regular' },
  'Noto Sans Mono CJK SC',
  'Noto Color Emoji',
})
config.font_size = 11.0
config.line_height = 1.05
config.initial_cols = 110
config.initial_rows = 30
config.adjust_window_size_when_changing_font_size = false
config.window_padding = { left = 10, right = 10, top = 8, bottom = 8 }

-- 80% 不透明度：Mutter 不提供毛玻璃模糊，所以只做 alpha 不做 blur。
-- 不想要时把这一行删掉即可立即恢复纯色。
config.window_background_opacity = 0.8

-- 光标：闪烁竖条（终端里最常见、最不挡字）。
config.default_cursor_style = 'BlinkingBar'
config.cursor_blink_rate = 500
config.cursor_blink_ease_in = 'Constant'
config.cursor_blink_ease_out = 'Constant'
config.audible_bell = 'Disabled'
config.scrollback_lines = 10000

-- 标签栏：只开一个标签时自动隐藏，省下一行高度；不用 fancy 版本，
-- 配色跟 Catppuccin Mocha 对齐。
config.use_fancy_tab_bar = false
config.hide_tab_bar_if_only_one_tab = true
config.tab_max_width = 28
config.tab_bar_at_bottom = false
config.show_new_tab_button_in_tab_bar = false

-- 失焦的面板压暗一点，多面板时能一眼看出焦点在哪。
config.inactive_pane_hsb = { saturation = 0.85, brightness = 0.75 }

-- Catppuccin Mocha 官方调色板（与仓库 btop / starship 同源）。
local mocha = {
  rosewater = '#f5e0dc',
  flamingo = '#f2cdcd',
  pink = '#f5c2e7',
  mauve = '#cba6f7',
  red = '#f38ba8',
  maroon = '#eba0ac',
  peach = '#fab387',
  yellow = '#f9e2af',
  green = '#a6e3a1',
  teal = '#94e2d5',
  sky = '#89dceb',
  sapphire = '#74c7ec',
  blue = '#89b4fa',
  lavender = '#b4befe',
  text = '#cdd6f4',
  subtext1 = '#bac2de',
  subtext0 = '#a6adc8',
  overlay2 = '#9399b2',
  overlay1 = '#7f849c',
  overlay0 = '#6c7086',
  surface2 = '#585b70',
  surface1 = '#45475a',
  surface0 = '#313244',
  base = '#1e1e2e',
  mantle = '#181825',
  crust = '#11111b',
}

config.colors = {
  foreground = mocha.text,
  background = mocha.base,
  cursor_bg = mocha.rosewater,
  cursor_fg = mocha.base,
  cursor_border = mocha.rosewater,
  selection_fg = mocha.base,
  selection_bg = mocha.rosewater,
  scrollbar_thumb = mocha.surface2,
  split = mocha.surface1,
  compose_cursor = mocha.peach,

  ansi = {
    mocha.surface1,
    mocha.red,
    mocha.green,
    mocha.yellow,
    mocha.blue,
    mocha.pink,
    mocha.teal,
    mocha.subtext1,
  },
  brights = {
    mocha.surface2,
    mocha.red,
    mocha.green,
    mocha.yellow,
    mocha.blue,
    mocha.pink,
    mocha.teal,
    mocha.subtext0,
  },

  tab_bar = {
    background = mocha.mantle,
    inactive_tab_edge = mocha.mantle,
    active_tab = {
      bg_color = mocha.surface1,
      fg_color = mocha.text,
      intensity = 'Bold',
    },
    inactive_tab = {
      bg_color = mocha.mantle,
      fg_color = mocha.overlay1,
    },
    inactive_tab_hover = {
      bg_color = mocha.surface0,
      fg_color = mocha.subtext0,
      italic = true,
    },
    new_tab = {
      bg_color = mocha.mantle,
      fg_color = mocha.overlay1,
    },
    new_tab_hover = {
      bg_color = mocha.surface0,
      fg_color = mocha.mauve,
    },
  },
}

return config
