-- ============================================================
-- 文件树：neo-tree
--   空格 e  显示 / 隐藏文件树（也在 空格 菜单第一项）
--   聚焦文件树用 :Neotree focus
-- 在文件树内：? 查看全部按键，a 新建，d 删除，r 重命名
-- ============================================================
return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle<cr>", desc = "显示/隐藏文件树" },
    },
    opts = {
      close_if_last_window = true, -- 文件树是最后一个窗口时自动退出
      popup_border_style = "rounded",
      enable_git_status = true,
      enable_diagnostics = true,
      filesystem = {
        -- 显示隐藏文件和未被 Git 跟踪的文件
        filtered_items = {
          visible = true,
          hide_dotfiles = false,
          hide_gitignored = false,
        },
        -- 光标移动时自动定位当前文件
        follow_current_file = { enabled = true },
        -- 监听文件系统变化，外部增删文件时自动刷新
        use_libuv_file_watcher = true,
        -- 打开目录时用 neo-tree 代替 netrw
        hijack_netrw_behavior = "open_current",
      },
      window = {
        width = 32,
        mappings = {
          -- 空格是 leader：文件树里按空格直接打开常用菜单，
          -- 同时覆盖 neo-tree 默认的 toggle_node，避免抢占 leader
          ["<space>"] = function()
            require("config.menu").open("main")
          end,
        },
      },
      default_component_configs = {
        indent = {
          indent_size = 2,
          with_expanders = true,
        },
        git_status = {
          symbols = {
            added = "✚",
            modified = "✱",
            deleted = "✖",
            renamed = "➜",
            untracked = "★",
            ignored = "◌",
            unstaged = "✗",
            staged = "✓",
            conflict = "!",
          },
        },
      },
    },
  },
}
