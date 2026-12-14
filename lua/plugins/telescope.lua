-- ============================================================
-- 模糊查找：Telescope
-- 类似 VSCode 的 Ctrl+P 快速打开文件、全局搜索、命令面板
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
      -- 支持 VSCode 风格：:行号 跳行、@函数 搜索当前文件符号
      set("<C-p>", function()
        require("config.quick_open").open()
      end, "快速打开文件（: 行号、@ 符号）")
      set("<leader>ff", function()
        require("config.quick_open").open()
      end, "查找文件（: 行号、@ 符号）")
      set("<leader>fg", builtin.live_grep, "全局搜索内容")
      set("<leader>/", builtin.live_grep, "全局搜索内容")
      set("<leader>fw", builtin.grep_string, "搜索光标下的单词")
      set("<leader>fb", builtin.buffers, "查找已打开的缓冲区")
      set("<leader>fr", builtin.oldfiles, "最近打开的文件")
      set("<leader>fh", builtin.help_tags, "查找 Vim 帮助")
      set("<leader>fd", builtin.diagnostics, "项目诊断列表")
      set("<leader>fs", builtin.lsp_document_symbols, "当前文件符号")
      set("<leader>fS", builtin.lsp_workspace_symbols, "整个项目符号")
      set("<leader>fc", builtin.commands, "命令面板（类似 VSCode Ctrl+Shift+P）")
      set("<leader>f.", builtin.resume, "继续上一次搜索")

      -- 中文快捷键帮助面板：按 <leader>? 打开，可输入中文筛选
      set("<leader>?", function()
        require("config.keymap_help").open()
      end, "快捷键帮助面板（中文）")
      set("<leader>fK", builtin.keymaps, "全部按键（原始英文列表）")
    end,
  },
}
