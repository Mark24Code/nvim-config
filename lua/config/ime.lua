-- ============================================================
-- 中文输入法自动切换
--
-- 行为：
--   离开插入模式（Esc / Esc Esc）      切回英文输入法
--   普通模式按 Esc                     也确保切回英文
--   进入插入模式                       恢复上次离开插入模式时的输入法
--                                      上次是中文就中文，上次是英文就英文
--   终端模式按 Esc Esc 回到普通模式    切回英文输入法
--
-- 记忆只在“离开插入模式”时更新，命令行模式不会覆盖它，
-- 所以在中文插入后执行 : 命令，再按 i 仍会恢复中文。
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

local saved_im -- 上次离开插入模式时的输入法

local function get_current()
  if not backend then
    return nil
  end
  local out = vim.fn.system(backend.get)
  if vim.v.shell_error ~= 0 then
    return nil
  end
  local im = vim.trim(out)
  return im ~= "" and im or nil
end

local function set_im(id)
  if not backend or not id then
    return
  end
  -- 同步执行：macism / im-select 都是毫秒级命令。
  -- 这样 Esc 后立刻按 i 时，英文 -> 中文的切换不会被上一次异步任务覆盖。
  pcall(vim.fn.system, backend.set(id))
end

-- 切回英文（供 Esc / 终端映射和内部事件共用）
function M.to_english()
  if backend then
    set_im(backend.default)
  end
end

if backend then
  local group = vim.api.nvim_create_augroup("UserIme", { clear = true })

  -- 进入插入模式：恢复上次离开插入模式时的输入法
  vim.api.nvim_create_autocmd("InsertEnter", {
    group = group,
    callback = function()
      -- 终端缓冲区保持 shell 自己的输入习惯
      if vim.bo.buftype == "terminal" then
        return
      end
      if saved_im then
        set_im(saved_im)
      end
    end,
    desc = "进入插入模式时恢复上次的输入法",
  })

  -- 启动时：记住当前输入法，并切回英文，保证普通模式命令立即可用
  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    callback = function()
      -- 无界面模式（如脚本、CI）不做切换
      if #vim.api.nvim_list_uis() == 0 then
        return
      end
      if saved_im == nil then
        saved_im = get_current() or saved_im
      end
      set_im(backend.default)
    end,
    desc = "启动时切回英文输入法",
  })

  -- 离开插入模式（Esc、Esc Esc 的第一次 Esc）：记住当前输入法并切英文
  vim.api.nvim_create_autocmd("InsertLeave", {
    group = group,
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

  -- 命令行模式：只切英文，不覆盖插入模式的记忆
  vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = group,
    callback = function()
      if vim.bo.buftype == "terminal" then
        return
      end
      set_im(backend.default)
    end,
    desc = "离开命令行模式时切回英文输入法",
  })

  -- 终端模式按 Esc Esc 回到普通模式：切英文，但不影响插入模式的记忆
  vim.api.nvim_create_autocmd("TermLeave", {
    group = group,
    callback = function()
      set_im(backend.default)
    end,
    desc = "离开终端模式时切回英文输入法",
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

  -- 手动切换中文 / 英文输入法（:ImeToggle）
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
          "请先用系统快捷键切换到中文输入法一次（macOS 默认 Ctrl+Space），之后就可以用 :ImeToggle 切换",
          vim.log.levels.WARN
        )
      end
    else
      -- 手动切英文时同步更新记忆，进入插入模式后保持英文
      saved_im = backend.default
      set_im(backend.default)
      vim.notify("输入法：英文")
    end
  end
else
  function M.toggle()
    vim.notify(
      "未找到输入法切换工具：macOS 需要 macism，Windows 需要 im-select.exe，Linux 需要 fcitx5-remote 或 ibus",
      vim.log.levels.WARN
    )
  end
end

vim.api.nvim_create_user_command("ImeToggle", M.toggle, { desc = "切换中文 / 英文输入法" })

return M
