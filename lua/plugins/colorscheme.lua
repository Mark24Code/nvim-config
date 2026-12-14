-- ============================================================
-- 主题插件
--
-- 这些 colorscheme 由 lua/config/theme.lua 统一应用和切换。
-- 主题与终端 ANSI 调色板参考 Omarchy 的 colors.toml。
-- ============================================================
return {
  { "folke/tokyonight.nvim", lazy = false, priority = 1000 },
  { "catppuccin/nvim", name = "catppuccin", lazy = false, priority = 1000 },
  { "ellisonleao/gruvbox.nvim", lazy = false, priority = 1000 },
  { "neanias/everforest-nvim", lazy = false, priority = 1000 },
  { "EdenEast/nightfox.nvim", lazy = false, priority = 1000 },
  { "rose-pine/neovim", name = "rose-pine", lazy = false, priority = 1000 },
  { "rebelot/kanagawa.nvim", lazy = false, priority = 1000 },
}
