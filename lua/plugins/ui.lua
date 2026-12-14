-- ============================================================
-- 界面：状态栏、缓冲区标签栏、快捷键提示、LSP 进度
-- ============================================================
return {
  {
    "nvim-tree/nvim-web-devicons",
    lazy = true,
  },

  -- 状态栏
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        theme = "auto", -- 跟随当前主题
        globalstatus = false,
        component_separators = { left = "|", right = "|" },
        section_separators = { left = "", right = "" },
        disabled_filetypes = {
          statusline = { "alpha", "neo-tree" },
        },
      },
      sections = {
        lualine_a = { "mode" },
        lualine_b = { "branch", "diff" },
        lualine_c = {
          { "diagnostics", sources = { "nvim_diagnostic" } },
          { "filename", path = 1, symbols = { modified = " ●", readonly = " 只读", unnamed = "[未命名]" } },
        },
        lualine_x = {
          -- 常驻的快捷键提示，新手也能第一时间找到帮助
          {
            function()
              return "空格+? 查看快捷键"
            end,
            color = { fg = "#7aa2f7" },
          },
          "filetype",
        },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
    },
  },

  -- 顶部缓冲区标签（类似 VSCode 的编辑器标签页）
  {
    "akinsho/bufferline.nvim",
    version = "*",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        mode = "buffers",
        diagnostics = "nvim_lsp",
        show_buffer_close_icons = true,
        show_close_icon = false,
        separator_style = "thin",
        always_show_bufferline = true,
        offsets = {
          {
            filetype = "neo-tree",
            text = "文件树",
            text_align = "left",
            separator = true,
          },
        },
      },
    },
  },

  -- 按键提示：按下 leader 等前缀键后，自动弹出可用的快捷键
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      delay = 300,
      icons = { breadcrumb = "»", separator = "➜", group = "+" },
      -- 原生 Vim 键位（g、z、Ctrl-w、文本对象等）用中文说明覆盖默认英文
      spec = vim.list_extend({
        { "<leader>f", group = "查找 / 搜索" },
        { "<leader>g", group = "Git" },
        { "<leader>b", group = "缓冲区" },
        { "<leader>s", group = "分屏 / 窗口" },
        { "<leader>t", group = "终端" },
        { "<leader>c", group = "代码（LSP）" },
        { "<leader>u", group = "界面 / 主题" },
        { "<leader>r", group = "重新加载" },
      }, require("config.native_keys").which_key_spec()),
    },
    config = function(_, opts)
      require("which-key").setup(opts)
      -- 书签（' `）和寄存器（"）菜单的中文说明
      require("config.which_key_zh").setup()
    end,
  },

  -- LSP 加载进度（右下角小窗）
  {
    "j-hui/fidget.nvim",
    event = "LspAttach",
    opts = {},
  },
}
