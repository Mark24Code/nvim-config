-- ============================================================
-- 编辑增强：Git 标记、快速注释、自动括号
-- ============================================================
return {
  -- Git 行内标记与操作
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "" },
        topdelete = { text = "" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
      on_attach = function(bufnr)
        local gs = package.loaded.gitsigns
        local function m(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
        end

        -- Vim 惯例的 [ ] 前缀跳转
        m("]h", gs.next_hunk, "下一个 Git 改动")
        m("[h", gs.prev_hunk, "上一个 Git 改动")
        m("<leader>gp", gs.preview_hunk, "预览 Git 改动")
        m("<leader>gb", function() gs.blame_line({ full = true }) end, "查看当前行 Git 记录")
        m("<leader>gr", gs.reset_hunk, "还原当前改动")
        m("<leader>gd", gs.diffthis, "与 Git 版本对比")
      end,
    },
  },

  -- 注释：gcc 注释当前行，gc 注释选区
  {
    "numToStr/Comment.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {},
  },

  -- 自动补全括号、引号
  {
    "windwp/nvim-autopairs",
    lazy = false,
    opts = {},
  },
}
