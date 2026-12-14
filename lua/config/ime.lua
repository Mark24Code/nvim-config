-- ============================================================
-- 中文输入法自动切换
--
-- 普通模式：自动切回英文输入法
-- 插入模式：恢复之前使用的中文输入法
-- 终端缓冲区：不做处理，避免在 shell 里误切中文
--
-- 各平台需要的切换工具：
--   macOS:   brew install laishulu/homebrew/macism
--   Windows: 下载 im-select.exe 并放入 PATH
--            https://github.com/daipeihust/im-select
--   Linux:   fcitx5-remote（fcitx5）或 ibus（GNOME 自带）
-- ============================================================
local M = {}

local is_mac = vim.fn.has("mac") == 1
local is_win = vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1

-- 根据平台选择读取 / 切换输入法的命令
local backend
if is_mac and vim.fn.executable("macism") == 1 then
  backend = {
    get = { "macism" },
    set = function(id) return { "macism", id } end,
    default = "com.apple.keylayout.ABC", -- 英文键盘
  }
elseif is_win and vim.fn.executable("im-select.exe") == 1 then
  backend = {
    get = { "im-select.exe" },
    set = function(id) return { "im-select.exe", id } end,
    default = "1033", -- en-US
  }
elseif vim.fn.executable("fcitx5-remote") == 1 then
  backend = {
    get = { "fcitx5-remote", "-n" },
    set = function(id) return { "fcitx5-remote", "-s", id } end,
    default = "keyboard-us",
  }
elseif vim.fn.executable("ibus") == 1 then
  backend = {
    get = { "ibus", "engine" },
    set = function(id) return { "ibus", "engine", id } end,
    default = "xkb:us::eng",
  }
end

if not backend then
  return -- 没有可用的输入法切换工具，跳过
end

local saved_im -- 上次离开插入模式时保存的输入法（通常为中文）

local function get_current()
  local out = vim.fn.system(backend.get)
  if vim.v.shell_error ~= 0 then
    return nil
  end
  local im = vim.trim(out)
  return im ~= "" and im or nil
end

local function set_im(id)
  if not id then
    return
  end
  local cmd = backend.set(id)
  -- 异步切换，避免阻塞按键
  local ok = pcall(vim.fn.jobstart, cmd, { detach = true })
  if not ok then
    pcall(vim.fn.jobstart, cmd)
  end
end

vim.api.nvim_create_autocmd("InsertEnter", {
  group = vim.api.nvim_create_augroup("UserIme", { clear = true }),
  callback = function()
    -- 终端里保持原样
    if vim.bo.buftype == "terminal" then
      return
    end
    if saved_im then
      set_im(saved_im)
    end
  end,
  desc = "进入插入模式时恢复中文输入法",
})

-- 启动时：记住当前输入法，并切回英文，保证普通模式命令立即可用
vim.api.nvim_create_autocmd("VimEnter", {
  group = vim.api.nvim_create_augroup("UserIme", { clear = false }),
  callback = function()
    -- 无界面模式（如脚本、CI）不做切换
    if #vim.api.nvim_list_uis() == 0 then
      return
    end
    local current = get_current()
    if current then
      saved_im = current
    end
    set_im(backend.default)
  end,
  desc = "启动时切回英文输入法",
})

vim.api.nvim_create_autocmd({ "InsertLeave", "CmdlineLeave" }, {
  group = vim.api.nvim_create_augroup("UserIme", { clear = false }),
  callback = function()
    if vim.bo.buftype == "terminal" then
      return
    end
    local current = get_current()
    if current then
      saved_im = current
    end
    set_im(backend.default)
  end,
  desc = "离开插入模式时切回英文输入法",
})

-- macOS：从系统已启用的输入源里找一个中文输入法
local function detect_chinese_im()
  if not is_mac then
    return nil
  end
  local out = vim.fn.system({ "defaults", "read", "com.apple.HIToolbox", "AppleEnabledInputSources" })
  if vim.v.shell_error ~= 0 then
    return nil
  end
  for id in out:gmatch('"Input Mode"%s*=%s*"([^"]+)"') do
    local lower = id:lower()
    if
      lower:match("scim")
      or lower:match("squirrel")
      or lower:match("rime")
      or lower:match("pinyin")
      or lower:match("hanin")
      or lower:match("cangjie")
      or lower:match("zhuyin")
      or lower:match("wubi")
      or lower:match("stroke")
    then
      return id
    end
  end
  return nil
end

-- 手动切换中文 / 英文输入法（<leader>i 或 :ImeToggle）
function M.toggle()
  local current = get_current()
  if not current then
    vim.notify("无法读取当前输入法，请确认 macism / im-select 已安装", vim.log.levels.WARN)
    return
  end

  if current == backend.default then
    local target = saved_im
    if not target or target == backend.default then
      target = detect_chinese_im()
    end
    if target and target ~= current then
      saved_im = target
      set_im(target)
      vim.notify("输入法：中文（" .. target .. "）")
    else
      vim.notify(
        "请先用系统快捷键切换到中文输入法一次（macOS 默认 Ctrl+Space），之后就可以用 <leader>i 切换",
        vim.log.levels.WARN
      )
    end
  else
    saved_im = current
    set_im(backend.default)
    vim.notify("输入法：英文")
  end
end

vim.keymap.set("n", "<leader>i", M.toggle, { desc = "切换中文 / 英文输入法" })
vim.api.nvim_create_user_command("ImeToggle", M.toggle, { desc = "切换中文 / 英文输入法" })

return M
