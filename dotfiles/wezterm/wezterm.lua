-- HM 直链本文件到 ~/.config/wezterm/wezterm.lua，修改即生效。
local wezterm = require('wezterm')
local config = wezterm.config_builder()

-- XWayland 由 Mutter 提供标题栏/缩放；Wayland 下装饰选项无效。
config.enable_wayland = false
config.window_decorations = 'TITLE | RESIZE'

-- 适配 2880x1800@2x；CJK/emoji 回退防缺字。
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

-- Mutter 无背景模糊，仅设透明度。
config.window_background_opacity = 0.8

-- 闪烁竖条。
config.default_cursor_style = 'BlinkingBar'
config.cursor_blink_rate = 500
config.cursor_blink_ease_in = 'Constant'
config.cursor_blink_ease_out = 'Constant'
config.audible_bell = 'Disabled'
config.scrollback_lines = 10000

-- 单标签隐藏，使用简洁 Mocha 标签栏。
config.use_fancy_tab_bar = false
config.hide_tab_bar_if_only_one_tab = true
config.tab_max_width = 28
config.tab_bar_at_bottom = false
config.show_new_tab_button_in_tab_bar = false

-- 失焦面板压暗。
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
