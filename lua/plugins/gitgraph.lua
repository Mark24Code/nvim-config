-- ============================================================
-- Git 分支图
--
--   空格 g l  全部分支的提交图（浮窗）
--   空格 g L  当前分支的提交图（浮窗）
--   :GitGraph / :GitGraphCurrent  同上面两项
--
-- 分支图在浮窗中打开，不占用编辑器窗口；q / Esc 关闭，R 刷新。
-- 需要交互式 Git 操作时用 空格 g g 打开 Lazygit。
-- ============================================================
local state = { win = nil, all = true }

local function is_git_repo()
  vim.fn.system({ "git", "rev-parse", "--is-inside-work-tree" })
  return vim.v.shell_error == 0
end

local function close()
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    vim.api.nvim_win_close(state.win, true)
  end
  state.win = nil
end

local function open(all)
  if not is_git_repo() then
    vim.notify("当前目录不是 Git 仓库", vim.log.levels.WARN)
    return
  end

  if not (state.win and vim.api.nvim_win_is_valid(state.win)) then
    local width = math.min(math.max(80, math.floor(vim.o.columns * 0.9)), 180)
    local height = math.min(math.max(20, math.floor(vim.o.lines * 0.8)), 60)
    local buf = vim.api.nvim_create_buf(false, true)
    state.win = vim.api.nvim_open_win(buf, true, {
      relative = "editor",
      width = width,
      height = height,
      row = math.max(0, math.floor((vim.o.lines - height) / 2)),
      col = math.max(0, math.floor((vim.o.columns - width) / 2)),
      style = "minimal",
      border = "rounded",
      title = " Git 分支图 ",
      title_pos = "center",
    })
  else
    vim.api.nvim_set_current_win(state.win)
  end

  state.all = all
  require("gitgraph").draw({}, { all = all, max_count = 5000 })

  local map = vim.keymap.set
  map("n", "q", close, { buffer = 0, desc = "关闭 Git 分支图" })
  map("n", "<Esc>", close, { buffer = 0, desc = "关闭 Git 分支图" })
  map("n", "R", function()
    require("gitgraph").draw({}, { all = state.all, max_count = 5000 })
  end, { buffer = 0, desc = "刷新 Git 分支图" })
end

return {
  {
    "isakbm/gitgraph.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "GitGraph", "GitGraphCurrent" },
    keys = {
      { "<leader>gl", function() open(true) end, desc = "Git 分支图（全部分支）" },
      { "<leader>gL", function() open(false) end, desc = "Git 分支图（当前分支）" },
    },
    opts = {
      git_cmd = "git",
      symbols = {
        merge_commit = "M",
        commit = "*",
      },
      format = {
        timestamp = "%Y-%m-%d %H:%M",
        fields = { "hash", "timestamp", "author", "branch_name", "tag" },
      },
    },
    config = function(_, opts)
      require("gitgraph").setup(opts)
      vim.api.nvim_create_user_command("GitGraph", function()
        open(true)
      end, { desc = "打开 Git 分支图（全部分支）" })
      vim.api.nvim_create_user_command("GitGraphCurrent", function()
        open(false)
      end, { desc = "打开 Git 分支图（当前分支）" })
    end,
  },
}
