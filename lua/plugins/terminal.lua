-- ============================================================
-- 终端：toggleterm
--
--   空格 t       打开 / 隐藏终端（也在 空格 菜单里）
--   <C-\>        显示 / 隐藏终端（数字 + <C-\> 切换到对应编号的终端）
--   空格 g g     打开 Lazygit（在 空格 g 菜单里）
--
-- 其余终端操作已收进命令：
--   :Term            显示 / 隐藏终端
--   :Term 2          打开第 2 个终端
--   :TermFloat       浮动终端
--   :TermRight       右侧终端
--   :Lazygit         打开 Lazygit
--
-- 终端内：<Esc><Esc> 回到普通模式，Ctrl+h/j/k/l 切换到其他窗口
-- ============================================================
local lazygit_term

local function open_lazygit()
  if vim.fn.executable("lazygit") ~= 1 then
    vim.notify("未找到 lazygit：执行 :NvimBootstrap 或 brew install lazygit", vim.log.levels.WARN)
    return
  end
  local Terminal = require("toggleterm.terminal").Terminal
  if not lazygit_term then
    lazygit_term = Terminal:new({
      cmd = "lazygit",
      direction = "float",
      close_on_exit = true,
      start_in_insert = true,
      float_opts = { border = "rounded", winblend = 0 },
    })
  end
  lazygit_term:toggle()
end

return {
  {
    "akinsho/toggleterm.nvim",
    version = "*",
    cmd = { "ToggleTerm", "Lazygit", "Term", "TermFloat", "TermRight" },
    keys = {
      {
        "<C-\\>",
        function()
          local count = vim.v.count
          vim.cmd((count > 0 and tostring(count) or "") .. "ToggleTerm")
        end,
        desc = "终端（显示/隐藏，数字前缀切换编号）",
      },
      { "<leader>t", "<cmd>ToggleTerm<cr>", desc = "打开终端" },
      { "<leader>gg", open_lazygit, desc = "打开 Lazygit（Git 与分支）" },
    },
    config = function()
      require("toggleterm").setup({
        open_mapping = false, -- 上面的 <C-\> 已处理，避免重复映射
        direction = "horizontal",
        size = function(term)
          if term.direction == "horizontal" then
            return math.max(10, math.floor(vim.o.lines * 0.3))
          end
          return math.max(40, math.floor(vim.o.columns * 0.4))
        end,
        start_in_insert = true,
        persist_size = true,
        close_on_exit = true,
        hide_numbers = true,
        shading_factor = 2,
        shell = vim.o.shell, -- 跨平台使用系统默认 shell
        float_opts = { border = "rounded" },
      })

      -- 终端模式下的窗口切换（与普通模式保持一致）
      local map = vim.keymap.set
      -- Esc Esc 回到普通模式，并切回英文输入法（不依赖 TermLeave 的触发时机）
      map(
        "t",
        "<Esc><Esc>",
        "<C-\\><C-n>:lua require('config.ime').to_english()<cr>",
        { desc = "退出终端输入模式并切回英文输入法" }
      )
      map("t", "<C-h>", "<C-\\><C-n><C-w>h", { desc = "移动到左侧窗口" })
      map("t", "<C-j>", "<C-\\><C-n><C-w>j", { desc = "移动到下方窗口" })
      map("t", "<C-k>", "<C-\\><C-n><C-w>k", { desc = "移动到上方窗口" })
      map("t", "<C-l>", "<C-\\><C-n><C-w>l", { desc = "移动到右侧窗口" })

      -- 终端相关命令
      vim.api.nvim_create_user_command("Lazygit", open_lazygit, {
        desc = "打开 Lazygit（浮窗）",
      })
      vim.api.nvim_create_user_command("Term", function(opts)
        local count = opts.args
        if count ~= "" and not count:match("^%d+$") then
          vim.notify("用法：:Term [终端编号]", vim.log.levels.WARN)
          return
        end
        vim.cmd((count ~= "" and count or "") .. "ToggleTerm")
      end, {
        nargs = "?",
        desc = "打开终端（:Term 2 打开第 2 个）",
      })
      vim.api.nvim_create_user_command("TermFloat", function()
        vim.cmd("ToggleTerm direction=float")
      end, { desc = "打开浮动终端" })
      vim.api.nvim_create_user_command("TermRight", function()
        vim.cmd("ToggleTerm direction=vertical size=60")
      end, { desc = "打开右侧终端" })
    end,
  },
}
