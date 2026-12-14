-- ============================================================
-- 中文快捷键帮助面板
--
-- 执行 :KeymapHelp 打开（空格 ? 打开的是键盘示意图），
-- 输入中文即可筛选，例如“终端”“搜索”“重命名”。
-- 回车会把按键序列复制到剪贴板，方便按提示操作。
--
-- 面板会列出全部键位：配置和插件的键位（有中文说明的优先显示中文），
-- 以及原生 Vim 的常用键位（gg、z、文本对象等，统一用中文说明）。
-- ============================================================
local M = {}

local mode_label = {
  n = "普通",
  v = "可视",
  x = "可视",
  s = "选择",
  o = "操作",
  i = "插入",
  t = "终端",
  c = "命令",
}

local mode_order = { n = 1, v = 2, x = 2, s = 2, o = 3, i = 4, t = 5, c = 6 }

-- 原生 Vim / 插件的常用键位（这些没有本配置的中文描述）
local curated = {
  { mode = "n", lhs = ":w", desc = "保存文件（Vim 原生命令）" },
  { mode = "n", lhs = ":q", desc = "退出窗口（Vim 原生命令）" },
  { mode = "n", lhs = "u", desc = "撤销" },
  { mode = "n", lhs = "<C-r>", desc = "重做" },
  { mode = "n", lhs = "dd", desc = "删除当前行" },
  { mode = "n", lhs = "yy", desc = "复制当前行" },
  { mode = "n", lhs = "p", desc = "粘贴" },
  { mode = "n", lhs = "P", desc = "在光标前粘贴" },
  { mode = "n", lhs = "ciw", desc = "修改当前单词" },
  { mode = "n", lhs = "diw", desc = "删除当前单词" },
  { mode = "n", lhs = "%", desc = "跳到匹配的括号" },
  { mode = "n", lhs = "'", desc = "跳到书签所在行" },
  { mode = "n", lhs = "`", desc = "跳到书签的精确位置" },
  { mode = "n", lhs = '"', desc = "选择寄存器" },
  { mode = "i", lhs = "<C-r>", desc = "插入寄存器内容" },
  { mode = "n", lhs = "/", desc = "向下搜索" },
  { mode = "n", lhs = "?", desc = "向上搜索" },
  { mode = "n", lhs = "gg", desc = "跳到文件开头" },
  { mode = "n", lhs = "G", desc = "跳到文件末尾" },
  { mode = "n", lhs = "0", desc = "跳到行首" },
  { mode = "n", lhs = "^", desc = "跳到第一个非空字符" },
  { mode = "n", lhs = "$", desc = "跳到行尾" },
  { mode = "n", lhs = "za", desc = "展开 / 折叠当前代码块" },
  { mode = "n", lhs = "<C-w>v", desc = "垂直分屏（原生）" },
  { mode = "n", lhs = "<C-w>s", desc = "水平分屏（原生）" },
  { mode = "n", lhs = "<C-w>h", desc = "切到左侧窗口（原生）" },
  { mode = "n", lhs = "<C-w>j", desc = "切到下方窗口（原生）" },
  { mode = "n", lhs = "<C-w>k", desc = "切到上方窗口（原生）" },
  { mode = "n", lhs = "<C-w>l", desc = "切到右侧窗口（原生）" },
  { mode = "n", lhs = "<C-w>=", desc = "均分所有分屏（原生）" },
  { mode = "n", lhs = "gcc", desc = "注释 / 取消注释当前行" },
  { mode = "n", lhs = "gc", desc = "注释 / 取消注释选区" },
  { mode = "v", lhs = "<", desc = "向左缩进" },
  { mode = "v", lhs = ">", desc = "向右缩进" },
  { mode = "v", lhs = "y", desc = "复制选区" },
  { mode = "v", lhs = "d", desc = "删除选区" },
  { mode = "v", lhs = "p", desc = "粘贴并替换选区" },
  { mode = "i", lhs = "<Esc>", desc = "回到普通模式" },
  { mode = "i", lhs = "<C-n>", desc = "补全：下一个候选" },
  { mode = "i", lhs = "<C-p>", desc = "补全：上一个候选" },
  { mode = "i", lhs = "<CR>", desc = "补全：确认选中项（无菜单时换行）" },
  { mode = "i", lhs = "<Tab>", desc = "补全：下一个候选 / 普通缩进" },
  { mode = "i", lhs = "<S-Tab>", desc = "补全：上一个候选" },
  { mode = "i", lhs = "<C-Space>", desc = "手动触发补全" },
  { mode = "i", lhs = "<C-e>", desc = "关闭补全菜单" },
}

local function pretty(lhs)
  lhs = lhs:gsub(" ", "空格 ")
  lhs = lhs:gsub("<[Ll]eader>", "空格")
  return lhs
end

-- 中文友好的模糊匹配：
-- 1. 输入的中文/英文词按空格分隔，每个词都能在条目中按顺序找到
-- 2. 支持部分中文（如“终搜”匹配“终端…搜索…”）
local function chinese_score(prompt, ordinal)
  prompt = (prompt or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if prompt == "" then
    return 0
  end

  local text = (ordinal or ""):lower()
  local score = 0

  for term in prompt:gmatch("%S+") do
    local start = text:find(term, 1, true)
    if start then
      score = score + math.min(start, 100)
    else
      -- 逐字符按顺序匹配（按 UTF-8 字符分割）
      local pos = 1
      for ch in term:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        local found = text:find(ch, pos, true)
        if not found then
          return -1 -- 不匹配，过滤掉
        end
        pos = found + #ch
      end
      score = score + 200
    end
  end

  return score
end

local function is_plug(m)
  if type(m.lhs) == "string" and m.lhs:find("<[Pp]lug>", 1, true) then
    return true
  end
  return type(m.rhs) == "string" and m.rhs:find("<[Pp]lug>", 1, true) ~= nil
end

-- 没有说明时，用命令本身当说明（例如 :brewind）
local function command_desc(m)
  local rhs = m.rhs
  if type(rhs) ~= "string" or rhs == "" then
    return nil
  end
  if rhs:match("^<[Cc]md>") then
    return nil
  end
  rhs = rhs:gsub("^:%s*", ""):gsub("^%s+", ""):gsub("\\<[cC][rR]>$", ""):gsub("<[cC][rR]>$", "")
  if rhs == "" then
    return nil
  end
  if #rhs > 36 then
    rhs = rhs:sub(1, 36) .. "…"
  end
  return "命令：" .. rhs
end

local function collect()
  local seen = {}
  local entries = {}

  local function add(entry)
    local key = entry.mode .. "\0" .. entry.lhs
    if not seen[key] then
      seen[key] = true
      entries[#entries + 1] = entry
    end
  end

  -- 配置和插件里的全部键位（缓冲区内的 gitsigns / LSP 也会包含）
  -- 没有中文说明的保留插件自己的英文说明，再不行就用命令本身
  for _, mode in ipairs({ "n", "v", "x", "s", "o", "i", "t", "c" }) do
    local maps = vim.api.nvim_get_keymap(mode)
    if vim.api.nvim_buf_is_valid(0) then
      vim.list_extend(maps, vim.api.nvim_buf_get_keymap(0, mode))
    end
    for _, m in ipairs(maps) do
      if not is_plug(m) then
        local desc = m.desc
        if desc == nil or desc == "" then
          desc = command_desc(m)
        end
        add({ mode = mode, lhs = m.lhs, desc = desc or "（无说明）", source = "配置 / 插件" })
      end
    end
  end

  -- 原生 Vim 与插件的常用键位
  for _, e in ipairs(curated) do
    e.source = "Vim / 插件"
    add(e)
  end

  -- 原生 Vim 键位（gg、z 前缀、文本对象、窗口等），和 which-key 弹窗保持一致
  for _, e in ipairs(require("config.native_keys").help_entries()) do
    add(e)
  end

  table.sort(entries, function(a, b)
    local ma, mb = mode_order[a.mode] or 9, mode_order[b.mode] or 9
    if ma ~= mb then
      return ma < mb
    end
    return pretty(a.lhs) < pretty(b.lhs)
  end)

  return entries
end

function M.open()
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local sorters = require("telescope.sorters")
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  local entries = collect()
  local sorter = sorters.new({
    -- 注意：Telescope 以冒号方式调用，第一个参数是 sorter 本身
    scoring_function = function(_, prompt, ordinal)
      return chinese_score(prompt, ordinal)
    end,
  })

  local picker = pickers.new({}, {
    prompt_title = "快捷键帮助（中文搜索，回车复制）",
    results_title = "按键",
    finder = finders.new_table({
      results = entries,
      entry_maker = function(entry)
        local lhs = pretty(entry.lhs)
        local label = mode_label[entry.mode] or entry.mode
        return {
          value = entry,
          display = string.format("%s  %-18s %s", label, lhs, entry.desc),
          ordinal = table.concat({ label, lhs, entry.desc, entry.source or "" }, " "),
        }
      end,
    }),
    sorter = sorter,
    previewer = false,
    layout_config = { width = 0.65, height = 0.7 },
    attach_mappings = function(prompt_bufnr)
      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if not entry then
          return
        end
        local keys = pretty(entry.value.lhs)
        local ok = pcall(vim.fn.setreg, "+", keys)
        if not ok then
          pcall(vim.fn.setreg, '"', keys)
        end
        vim.notify("已复制快捷键：" .. keys, vim.log.levels.INFO)
      end)
      return true
    end,
  })
  picker:find()
  return picker
end

M._score = chinese_score -- 便于测试

return M
