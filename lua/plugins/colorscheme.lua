-- ============================================================
-- 颜色主题：Tokyo Night
-- ============================================================
return {
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000, -- 最先加载，避免启动时闪烁
    opts = {
      style = "night", -- night / storm / moon
      styles = {
        comments = { italic = true }, -- 注释斜体，层次更清晰
        keywords = { italic = true },
        sidebars = "dark",
        floats = "dark",
      },
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight")
    end,
  },
}
