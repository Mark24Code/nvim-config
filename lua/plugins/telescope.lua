-- ============================================================
-- 模糊查找：Telescope
-- 类似 VSCode 的 Ctrl+P 快速打开文件
--
--   空格 f f  查找文件（: 行号、@ 符号）
--   空格 f g  全局搜索内容
--   空格 f w  搜索光标下的单词
--   <C-p>     快速打开文件
--
-- 其余查找功能已收进命令：
--   :Buffers  :Recent  :HelpTags  :Diagnostics  :Symbols
--   :WorkspaceSymbols  :Commands  :ResumeSearch  :Keymaps
-- ============================================================
return {
  {
    "nvim-telescope/telescope.nvim",
    lazy = false, -- 保证启动时就注册好快捷键
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
    },
    config = function()
      local telescope = require("telescope")
      local actions = require("telescope.actions")
      local builtin = require("telescope.builtin")

      telescope.setup({
        defaults = {
          prompt_prefix = "  查找: ",
          selection_caret = " ",
          path_display = { "smart" },
          sorting_strategy = "ascending",
          layout_strategy = "horizontal",
          layout_config = {
            prompt_position = "top",
            preview_width = 0.5,
          },
          -- 大项目里忽略这些目录，搜索更快
          file_ignore_patterns = {
            "^%.git/", "node_modules", "dist/", "build/", "target/",
            "%.venv/", "__pycache__", "%.cache/",
          },
          mappings = {
            i = {
              ["<C-j>"] = actions.move_selection_next,
              ["<C-k>"] = actions.move_selection_previous,
              ["<Esc>"] = actions.close,
            },
            n = {
              ["q"] = actions.close,
            },
          },
        },
        pickers = {
          find_files = {
            hidden = true, -- 显示以点开头的文件（.env、.gitignore 等）
          },
        },
      })

      ------------------------------------------------------------------
      -- 快捷键
      ------------------------------------------------------------------
      local set = function(lhs, rhs, desc)
        vim.keymap.set("n", lhs, rhs, { silent = true, desc = desc })
      end

      -- 最常用的搜索（类似 VSCode Ctrl+P）
      -- 支持 VSCode 风格：:行号 跳行、@符号 搜索当前文件符号
      set("<C-p>", function()
        require("config.quick_open").open()
      end, "快速打开文件（: 行号、@ 符号）")
      set("<leader>ff", function()
        require("config.quick_open").open()
      end, "查找文件（: 行号、@ 符号）")
      set("<leader>fg", builtin.live_grep, "全局搜索内容")
      set("<leader>fw", builtin.grep_string, "搜索光标下的单词")
    end,
  },
}
