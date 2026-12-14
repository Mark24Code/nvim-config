-- ============================================================
-- 空格菜单：VSCode 左侧栏风格的常用入口
--
-- 按空格（稍等片刻）打开，或直接按 空格 + 对应按键：
--   e  目录树
--   f  搜索替换（子菜单）
--   g  Git 与分支（子菜单）
--   l  插件管理
--   t  打开终端
--   r  重载配置
--   ?  快捷键键盘（右下角）
--
-- 底部的保存 / 退出单独占一行：
--   q 退出窗口   Q 退出   w 保存文件   W 保存所有
--
-- 六个入口各用一种颜色，键盘示意图沿用同一套颜色。
-- 其余功能不再占用空格菜单，统一通过 : 命令使用（见 config/commands.lua）。
-- ============================================================
local M = {}

local WIDTH = 60

local state = {
  win = nil,
  buf = nil,
  origin = nil,
  view = "main",
  maps = {},
}

local ns = vim.api.nvim_create_namespace("user_menu")

-- ------------------------------------------------------------
-- 颜色：全部 link 到主题内置组，切换主题时自动跟随
-- ------------------------------------------------------------
vim.api.nvim_set_hl(0, "UserMenuBlue", { link = "Function", default = true })
vim.api.nvim_set_hl(0, "UserMenuCyan", { link = "Type", default = true })
vim.api.nvim_set_hl(0, "UserMenuGreen", { link = "String", default = true })
vim.api.nvim_set_hl(0, "UserMenuPurple", { link = "Statement", default = true })
vim.api.nvim_set_hl(0, "UserMenuOrange", { link = "Number", default = true })
vim.api.nvim_set_hl(0, "UserMenuYellow", { link = "DiagnosticWarn", default = true })
vim.api.nvim_set_hl(0, "UserMenuRed", { link = "DiagnosticError", default = true })
vim.api.nvim_set_hl(0, "UserMenuGray", { link = "Comment", default = true })

vim.api.nvim_set_hl(0, "UserMenuKey", { link = "Function", default = true })
vim.api.nvim_set_hl(0, "UserMenuLabel", { bold = true })
vim.api.nvim_set_hl(0, "UserMenuDesc", { link = "Comment", default = true })
vim.api.nvim_set_hl(0, "UserMenuSep", { link = "NonText", default = true })

local function disp(text)
  return vim.fn.strdisplaywidth(text or "")
end

-- 用码位生成 Nerd Font 图标，避免源码里出现难维护的字形
local function nf(codepoint)
  return vim.fn.nr2char(codepoint)
end

-- ------------------------------------------------------------
-- 菜单动作
-- ------------------------------------------------------------
local act = {}

function act.tree()
  vim.cmd("Neotree toggle")
end

function act.plugins()
  vim.cmd("Lazy")
end

function act.terminal()
  vim.cmd("ToggleTerm")
end

function act.reload()
  require("config.reload").reload()
end

function act.write()
  vim.cmd("write")
end

function act.write_all()
  vim.cmd("wall")
end

function act.quit_window()
  vim.cmd("quit")
end

function act.quit_all()
  vim.cmd("quitall!")
end

-- 搜索与替换
function act.find()
  require("config.quick_open").open()
end

function act.grep()
  require("telescope.builtin").live_grep()
end

function act.grep_word()
  require("telescope.builtin").grep_string()
end

function act.replace()
  -- grug-far 是按需加载的插件，先让 lazy 载入再调用
  require("lazy").load({ plugins = { "grug-far.nvim" } })
  require("grug-far").open()
end

function act.replace_word()
  require("lazy").load({ plugins = { "grug-far.nvim" } })
  require("grug-far").open({
    prefills = {
      search = vim.fn.expand("<cword>"),
      flags = "--fixed-strings",
    },
  })
end

-- Git 与分支
function act.lazygit()
  vim.cmd("Lazygit")
end

function act.gitgraph_all()
  vim.cmd("GitGraph")
end

function act.gitgraph_current()
  vim.cmd("GitGraphCurrent")
end

local function hunk(command)
  return function()
    local ok = pcall(vim.cmd, "Gitsigns " .. command)
    if not ok then
      vim.notify("当前文件没有可用的 Git 改动", vim.log.levels.WARN)
    end
  end
end

act.hunk_preview = hunk("preview_hunk")
act.hunk_blame = hunk("blame_line")
act.hunk_reset = hunk("reset_hunk")
act.hunk_diff = hunk("diffthis")

-- ------------------------------------------------------------
-- 视图
-- ------------------------------------------------------------
local views = {
  main = {
    title = "常用菜单",
    items = {
      { key = "e", icon = nf(0xf07b), label = "目录树", desc = "显示 / 隐藏文件树", accent = "UserMenuBlue", action = act.tree },
      { key = "f", icon = nf(0xf002), label = "搜索替换", desc = "查找文件 / 全局搜索 / 替换", accent = "UserMenuCyan", view = "search" },
      { key = "g", icon = nf(0xf126), label = "Git 与分支", desc = "Lazygit / 分支图 / 改动", accent = "UserMenuGreen", view = "git" },
      { key = "l", icon = nf(0xf1e6), label = "插件管理", desc = "Lazy 插件管理器", accent = "UserMenuPurple", action = act.plugins },
      { key = "t", icon = nf(0xf120), label = "打开终端", desc = "显示 / 隐藏终端", accent = "UserMenuOrange", action = act.terminal },
      { key = "r", icon = nf(0xf021), label = "重载配置", desc = "保留已打开的文件", accent = "UserMenuYellow", action = act.reload },
    },
    footer = true,
    help = true,
  },

  search = {
    title = "搜索替换",
    back = true,
    accent = "UserMenuCyan",
    items = {
      { key = "f", label = "查找文件", desc = "支持 :行号 和 @符号", action = act.find },
      { key = "g", label = "全局搜索", desc = "在整个项目中搜索内容", action = act.grep },
      { key = "r", label = "搜索替换", desc = "实时预览 diff 后写入文件", action = act.replace },
      { key = "w", label = "搜索光标下的单词", desc = "用当前单词做全局搜索", action = act.grep_word },
      { key = "W", label = "替换光标下的单词", desc = "用当前单词做项目替换", action = act.replace_word },
    },
  },

  git = {
    title = "Git 与分支",
    back = true,
    accent = "UserMenuGreen",
    items = {
      { key = "g", label = "打开 Lazygit", desc = "提交 / 分支 / 远程操作", action = act.lazygit },
      { key = "l", label = "分支图（全部）", desc = "所有分支的提交历史", action = act.gitgraph_all },
      { key = "L", label = "分支图（当前）", desc = "当前分支的提交历史", action = act.gitgraph_current },
      { key = "p", label = "预览改动", desc = "查看光标所在的 Git 改动", action = act.hunk_preview },
      { key = "b", label = "行记录", desc = "查看当前行的提交信息", action = act.hunk_blame },
      { key = "r", label = "还原改动", desc = "丢弃光标所在的改动块", action = act.hunk_reset },
      { key = "d", label = "与 Git 版本对比", desc = "打开当前文件的 diff", action = act.hunk_diff },
    },
  },

  keyboard = {
    title = "快捷键键盘",
    kind = "keyboard",
    back = true,
  },
}

-- ------------------------------------------------------------
-- 拼装一行，同时记录高亮区间（按字节）
-- ------------------------------------------------------------
local function make_line(parts)
  local line = ""
  local marks = {}
  for _, part in ipairs(parts) do
    local text, hl = part[1], part[2]
    local start = #line
    line = line .. text
    if hl and #text > 0 then
      marks[#marks + 1] = { start, #line, hl }
    end
  end
  return line, marks
end

local function item_line(item, accent)
  accent = accent or item.accent or "UserMenuKey"
  local key = item.key .. (item.view and " ›" or "")
  local icon = item.icon and (item.icon .. " ") or ""

  local parts = {
    { "  " },
    { icon, accent },
    { item.label, "UserMenuLabel" },
    { "   " .. (item.desc or ""), "UserMenuDesc" },
  }

  local used = 0
  for _, part in ipairs(parts) do
    used = used + disp(part[1])
  end

  local pad = math.max(1, WIDTH - 2 - used - disp(key))
  parts[#parts + 1] = { string.rep(" ", pad) }
  parts[#parts + 1] = { key, accent }
  return make_line(parts)
end

local function footer_parts()
  return {
    { "  " },
    { "q", "UserMenuRed" }, { " 退出窗口   ", "UserMenuDesc" },
    { "Q", "UserMenuRed" }, { " 退出   ", "UserMenuDesc" },
    { "w", "UserMenuRed" }, { " 保存文件   ", "UserMenuDesc" },
    { "W", "UserMenuRed" }, { " 保存所有", "UserMenuDesc" },
  }
end

-- ------------------------------------------------------------
-- 键盘示意图
-- ------------------------------------------------------------
local key_accent = {
  E = "UserMenuBlue",
  F = "UserMenuCyan",
  G = "UserMenuGreen",
  L = "UserMenuPurple",
  T = "UserMenuOrange",
  R = "UserMenuYellow",
  W = "UserMenuRed",
  Q = "UserMenuRed",
  ["?"] = "UserMenuGray",
}

local function border_parts(left, mid, right)
  return { { left .. "───" .. string.rep(mid .. "───", 9) .. right, "UserMenuSep" } }
end

-- 把一组 parts 居中到菜单宽度
local function centered_line(parts)
  local used = 0
  for _, part in ipairs(parts) do
    used = used + disp(part[1])
  end
  local pad = math.max(0, math.floor((WIDTH - used) / 2))
  local out = { { string.rep(" ", pad) } }
  for _, part in ipairs(parts) do
    out[#out + 1] = part
  end
  return make_line(out)
end

local function key_row(keys)
  local parts = {
    { "│", "UserMenuSep" },
  }
  for _, key in ipairs(keys) do
    parts[#parts + 1] = { " ", "UserMenuSep" }
    parts[#parts + 1] = { key, key_accent[key] or "UserMenuDesc" }
    parts[#parts + 1] = { " ", "UserMenuSep" }
    parts[#parts + 1] = { "│", "UserMenuSep" }
  end
  return parts
end

local function legend_line(entries)
  local parts = {}
  for _, entry in ipairs(entries) do
    parts[#parts + 1] = { entry[1], entry[2] }
    parts[#parts + 1] = { entry[3], "UserMenuDesc" }
  end
  return parts
end

local function build_keyboard()
  local lines, marks = {}, {}

  local function add(line, line_marks)
    lines[#lines + 1] = line or ""
    marks[#marks + 1] = line_marks or {}
  end

  add("")
  add(centered_line(border_parts("┌", "┬", "┐")))
  add(centered_line(key_row({ "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P" })))
  add(centered_line(border_parts("├", "┼", "┤")))
  add(centered_line(key_row({ "A", "S", "D", "F", "G", "H", "J", "K", "L", ";" })))
  add(centered_line(border_parts("├", "┼", "┤")))
  add(centered_line(key_row({ "Z", "X", "C", "V", "B", "N", "M", ",", ".", "?" })))
  add(centered_line(border_parts("└", "┴", "┘")))

  add("")

  add(centered_line(legend_line({
    { "E", "UserMenuBlue", " 目录树      " },
    { "F", "UserMenuCyan", " 搜索替换      " },
    { "G", "UserMenuGreen", " Git 与分支" },
  })))
  add(centered_line(legend_line({
    { "L", "UserMenuPurple", " 插件管理      " },
    { "T", "UserMenuOrange", " 打开终端      " },
    { "R", "UserMenuYellow", " 重载配置" },
  })))
  add(centered_line(legend_line({
    { "W", "UserMenuRed", " 保存 / 全部保存  " },
    { "Q", "UserMenuRed", " 退出 / 退出全部  " },
    { "?", "UserMenuGray", " 快捷键总览" },
  })))

  add("")

  local left_hint = "按彩色字母直接打开"
  local right_hint = "Esc  返回主菜单"
  local pad = math.max(1, WIDTH - 4 - disp(left_hint) - disp(right_hint))
  add(make_line({
    { "  " },
    { left_hint, "UserMenuDesc" },
    { string.rep(" ", pad) },
    { right_hint, "UserMenuDesc" },
  }))
  add("")

  return lines, marks
end

-- ------------------------------------------------------------
-- 构建视图
-- ------------------------------------------------------------
local function build(view_name)
  local view = views[view_name]

  if view.kind == "keyboard" then
    return build_keyboard()
  end

  local lines, marks = {}, {}

  local function add(line, line_marks)
    lines[#lines + 1] = line or ""
    marks[#marks + 1] = line_marks or {}
  end

  add("")

  for _, item in ipairs(view.items) do
    add(item_line(item, view.accent))
  end

  add("")

  if view.footer then
    add(make_line({
      { "  " .. string.rep("─", WIDTH - 4), "UserMenuSep" },
    }))
    add(make_line(footer_parts()))
    add("")
  end

  if view.help then
    local label = "  快捷键键盘"
    local pad = math.max(1, WIDTH - 2 - disp("?") - disp(label))
    add(make_line({
      { string.rep(" ", pad) },
      { "?", "UserMenuGray" },
      { label, "UserMenuDesc" },
    }))
  elseif view.back then
    local hint = "Esc  返回主菜单    q  关闭"
    local pad = math.max(1, WIDTH - 2 - disp(hint))
    add(make_line({
      { string.rep(" ", pad) },
      { hint, "UserMenuDesc" },
    }))
  end

  add("")

  return lines, marks
end

-- ------------------------------------------------------------
-- 窗口与按键
-- ------------------------------------------------------------
local function clear_maps()
  if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
    state.maps = {}
    return
  end
  for _, key in ipairs(state.maps) do
    pcall(vim.keymap.del, "n", key, { buffer = state.buf })
  end
  state.maps = {}
end

local function bind(key, fn)
  vim.keymap.set("n", key, fn, {
    buffer = state.buf,
    nowait = true,
    silent = true,
  })
  state.maps[#state.maps + 1] = key
end

local function run(fn)
  local origin = state.origin
  M.close()
  if origin and vim.api.nvim_win_is_valid(origin) then
    vim.api.nvim_set_current_win(origin)
  end
  vim.schedule(function()
    local ok, err = pcall(fn)
    if not ok then
      vim.notify("菜单操作失败：" .. tostring(err), vim.log.levels.ERROR)
    end
  end)
end

local render

local function navigate(view_name)
  render(view_name)
end

function M.close()
  state.origin = nil
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    vim.api.nvim_win_close(state.win, true)
  end
  state.win = nil
  state.buf = nil
  state.maps = {}
end

render = function(view_name)
  local view = views[view_name]
  if not view then
    return
  end
  state.view = view_name

  local lines, marks = build(view_name)

  clear_maps()

  vim.bo[state.buf].modifiable = true
  vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
  vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)

  for row, line_marks in ipairs(marks) do
    for _, mark in ipairs(line_marks) do
      vim.api.nvim_buf_set_extmark(state.buf, ns, row - 1, mark[1], {
        end_col = mark[2],
        hl_group = mark[3],
      })
    end
  end

  vim.bo[state.buf].modifiable = false

  local height = math.min(#lines, math.max(4, vim.o.lines - 4))
  local width = math.min(WIDTH, math.max(20, vim.o.columns - 4))
  vim.api.nvim_win_set_config(state.win, {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    style = "minimal",
    border = "rounded",
    title = " " .. view.title .. " ",
    title_pos = "center",
    zindex = 300,
  })

  if view.kind == "keyboard" then
    bind("e", function() run(act.tree) end)
    bind("f", function() navigate("search") end)
    bind("g", function() navigate("git") end)
    bind("l", function() run(act.plugins) end)
    bind("t", function() run(act.terminal) end)
    bind("r", function() run(act.reload) end)
    bind("w", function() run(act.write) end)
    bind("W", function() run(act.write_all) end)
    bind("q", function() run(act.quit_window) end)
    bind("Q", function() run(act.quit_all) end)
    bind("?", function() navigate("main") end)
    bind("<Esc>", function() navigate("main") end)
  else
    for _, item in ipairs(view.items) do
      if item.view then
        bind(item.key, function()
          navigate(item.view)
        end)
      else
        bind(item.key, function()
          run(item.action)
        end)
      end
    end

    if view.footer then
      bind("q", function() run(act.quit_window) end)
      bind("Q", function() run(act.quit_all) end)
      bind("w", function() run(act.write) end)
      bind("W", function() run(act.write_all) end)
    end

    if view.help then
      bind("?", function() navigate("keyboard") end)
      bind("<Esc>", M.close)
    elseif view.back then
      bind("<Esc>", function() navigate("main") end)
      bind("q", M.close)
    end
  end

  if vim.api.nvim_win_is_valid(state.win) then
    vim.api.nvim_win_set_cursor(state.win, { 2, 0 })
  end
end

-- ------------------------------------------------------------
-- 打开 / 注册
-- ------------------------------------------------------------
function M.open(view_name)
  view_name = view_name or "main"
  if not views[view_name] then
    view_name = "main"
  end

  if state.win and vim.api.nvim_win_is_valid(state.win) then
    render(view_name)
    return
  end

  state.origin = vim.api.nvim_get_current_win()
  state.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[state.buf].bufhidden = "wipe"
  vim.bo[state.buf].filetype = "user-menu"
  vim.bo[state.buf].swapfile = false

  local height = 16
  local width = math.min(WIDTH, math.max(20, vim.o.columns - 4))
  state.win = vim.api.nvim_open_win(state.buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    style = "minimal",
    border = "rounded",
    title = " 常用菜单 ",
    title_pos = "center",
    zindex = 300,
  })

  local win = state.win
  vim.wo[win].cursorline = false
  vim.wo[win].wrap = false

  vim.api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(win),
    once = true,
    callback = function()
      if state.win == win then
        state.win = nil
        state.buf = nil
        state.maps = {}
      end
    end,
  })

  render(view_name)
end

function M.setup()
  local function map(lhs, fn, desc)
    vim.keymap.set("n", lhs, fn, { silent = true, desc = desc })
  end

  -- 空格：稍等片刻打开主菜单；直接按 空格+e 等仍然立即执行
  map("<leader>", function()
    M.open("main")
  end, "常用菜单")
  map("<leader>f", function()
    M.open("search")
  end, "搜索替换")
  map("<leader>g", function()
    M.open("git")
  end, "Git 与分支")
  map("<leader>?", function()
    M.open("keyboard")
  end, "快捷键键盘")

  vim.api.nvim_create_user_command("Menu", function()
    M.open("main")
  end, { desc = "打开常用菜单" })

  vim.api.nvim_create_user_command("MenuKeys", function()
    M.open("keyboard")
  end, { desc = "打开快捷键键盘" })
end

return M
