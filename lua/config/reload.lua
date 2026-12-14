-- ============================================================
-- 重新载入配置（保留当前会话）
--
--   <leader>rr   或  :ConfigReload
--
-- 使用 Neovim 0.13+ 的 :restart：保存当前窗口/缓冲区会话，重启
-- Nvim 服务并重新执行 init.lua 和 lazy.nvim，然后恢复会话。
-- 有未保存文件时会拒绝执行，避免丢失修改。
--
-- 文件树（neo-tree）的缓冲区是虚拟的，重启后被会话恢复会和新实例
-- 重名（E95: Buffer with this name already exists）。所以重启前先把
-- 文件树收起来，重启后再按原来的位置和焦点状态恢复。已打开的文件
-- 窗口和缓冲区不受影响。
-- ============================================================
local M = {}

local function state_file()
  return vim.fn.stdpath("state") .. "/reload-tree"
end

-- 当前所有 neo-tree 窗口
local function tree_windows()
  local wins = {}
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree" then
      wins[#wins + 1] = win
    end
  end
  return wins
end

local function is_tree_buffer(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end
  if vim.bo[buf].filetype == "neo-tree" then
    return true
  end
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
  return name:match("^neo%-tree .+ %[%d+%]$") ~= nil
end

-- 重启前：关闭文件树并清掉它的缓冲区，记下位置和焦点状态
function M._close_tree_for_restart()
  local wins = tree_windows()
  if #wins == 0 then
    return
  end
  -- 文件树是唯一的窗口时就别关了（关掉等于退出编辑器）
  if #vim.api.nvim_list_wins() <= #wins then
    return
  end

  local position = "left"
  local focused = vim.api.nvim_get_current_win() == wins[1]
  pcall(function()
    local mgr = require("neo-tree.sources.manager")
    local st = mgr.get_state("filesystem", vim.api.nvim_win_get_tabpage(wins[1]), wins[1])
    if st and st.current_position then
      position = st.current_position
    end
  end)

  for _, win in ipairs(wins) do
    pcall(vim.api.nvim_win_close, win, true)
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if is_tree_buffer(buf) then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end

  local f = io.open(state_file(), "w")
  if f then
    f:write(position, " ", focused and "1" or "0", "\n")
    f:close()
  end
end

-- 重启后：恢复文件树（位置不变；原来没聚焦就不抢焦点）
function M._restore_tree_after_startup()
  local file = io.open(state_file(), "r")
  if not file then
    return
  end
  local content = file:read("*l") or ""
  file:close()
  os.remove(state_file())

  local position, focused = content:match("^(%S+)%s+(%d)$")
  position = position or "left"
  focused = focused == "1"
  -- current / float 之类的特殊位置恢复成侧边栏，避免顶掉已打开的文件窗口
  if position == "current" or position == "float" then
    position = "left"
  end

  vim.defer_fn(function()
    -- 启动时可能已经自动打开过文件树，避免重复打开
    if #tree_windows() > 0 then
      return
    end
    local ok = pcall(function()
      require("lazy").load({ plugins = { "neo-tree.nvim" } })
      require("neo-tree.command").execute({
        action = focused and "focus" or "show",
        position = position,
      })
    end)
    if not ok then
      vim.notify("恢复文件树失败，按 <leader>e 重新打开", vim.log.levels.WARN)
    end
  end, 60)
end

function M.reload()
  if vim.fn.exists(":restart") ~= 2 then
    vim.notify("当前 Neovim 不支持 :restart，请手动重启 nvim", vim.log.levels.WARN)
    return
  end

  local modified = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified and vim.bo[buf].buftype == "" then
      local name = vim.api.nvim_buf_get_name(buf)
      modified[#modified + 1] = name ~= "" and vim.fn.fnamemodify(name, ":t") or "[未命名]"
    end
  end

  if #modified > 0 then
    vim.notify(
      ("有未保存的文件：%s。请先保存，再重载配置。"):format(table.concat(modified, ", ")),
      vim.log.levels.WARN
    )
    return
  end

  M._close_tree_for_restart()
  vim.cmd("restart")
end

function M.setup()
  vim.keymap.set("n", "<leader>rr", M.reload, { desc = "重新载入配置（保留会话）" })
  vim.api.nvim_create_user_command("ConfigReload", M.reload, { desc = "重新载入配置（保留会话）" })
  M._restore_tree_after_startup()
end

return M
