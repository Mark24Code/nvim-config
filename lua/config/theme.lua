-- ============================================================
-- 主题模块：切换 Neovim 配色 + 内置终端 ANSI 调色板
--
-- 配色与终端 16 色参考 Omarchy 的 themes/<name>/colors.toml。
-- 用法：
--   <leader>ut      打开主题选择器（可输入中文/英文搜索）
--   :Theme          同上
--   :Theme gruvbox  直接切换
--
-- 说明：
--   - 切换后 Neovim 界面和 :terminal 的 ANSI 颜色都会更新
--   - 已经打开的终端缓冲区需要重新打开才会应用新调色板
--   - 宿主终端（iTerm/Ghostty 等）的主题不受影响
-- ============================================================
local M = {}

local state_file = vim.fn.stdpath("state") .. "/theme"
local current = nil

-- 顺序：ANSI 0-15（black, red, green, yellow, blue, magenta, cyan, white,
-- bright black, bright red, bright green, bright yellow, bright blue,
-- bright magenta, bright cyan, bright white）
local themes = {
  {
    key = "tokyo-night",
    name = "Tokyo Night",
    aliases = "东京夜 深色 blueprint",
    mode = "dark",
    colorscheme = "tokyonight-night",
    setup = function()
      require("tokyonight").setup({
        style = "night",
        styles = {
          comments = { italic = true },
          keywords = { italic = true },
          sidebars = "dark",
          floats = "dark",
        },
      })
    end,
    ansi = {
      "#1a1b26", "#f7768e", "#9ece6a", "#e0af68",
      "#7aa2f7", "#ad8ee6", "#449dab", "#a9b1d6",
      "#414868", "#ff7a93", "#b9f27c", "#ff9e64",
      "#7da6ff", "#bb9af7", "#0db9d7", "#c0caf5",
    },
  },
  {
    key = "catppuccin",
    name = "Catppuccin Mocha",
    aliases = "猫卡布奇诺 摩卡 深色",
    mode = "dark",
    colorscheme = "catppuccin-mocha",
    setup = function()
      require("catppuccin").setup({
        flavour = "mocha",
        transparent_background = true,
        float = { transparent = true },
      })
    end,
    ansi = {
      "#1e1e2e", "#f38ba8", "#a6e3a1", "#f9e2af",
      "#89b4fa", "#f5c2e7", "#94e2d5", "#cdd6f4",
      "#585b70", "#f38ba8", "#a6e3a1", "#f9e2af",
      "#89b4fa", "#f5c2e7", "#94e2d5", "#cdd6f4",
    },
  },
  {
    key = "catppuccin-latte",
    name = "Catppuccin Latte",
    aliases = "猫卡布奇诺 拿铁 浅色",
    mode = "light",
    colorscheme = "catppuccin-latte",
    setup = function()
      require("catppuccin").setup({
        flavour = "latte",
        transparent_background = true,
        float = { transparent = true },
      })
    end,
    ansi = {
      "#eff1f5", "#d20f39", "#40a02b", "#df8e1d",
      "#1e66f5", "#ea76cb", "#179299", "#4c4f69",
      "#acb0be", "#d20f39", "#40a02b", "#df8e1d",
      "#1e66f5", "#ea76cb", "#179299", "#4c4f69",
    },
  },
  {
    key = "gruvbox",
    name = "Gruvbox",
    aliases = "复古 深色",
    mode = "dark",
    colorscheme = "gruvbox",
    setup = function()
      require("gruvbox").setup({ contrast = "medium" })
    end,
    ansi = {
      "#282828", "#ea6962", "#a9b665", "#d8a657",
      "#7daea3", "#d3869b", "#89b482", "#d4be98",
      "#665c54", "#ea6962", "#a9b665", "#d8a657",
      "#7daea3", "#d3869b", "#89b482", "#d4be98",
    },
  },
  {
    key = "everforest",
    name = "Everforest",
    aliases = "常青林 森林 深色",
    mode = "dark",
    colorscheme = "everforest",
    setup = function()
      require("everforest").setup({
        background = "soft",
        transparent_background_level = 2,
      })
    end,
    ansi = {
      "#2d353b", "#e67e80", "#a7c080", "#dbbc7f",
      "#7fbbb3", "#d699b6", "#83c092", "#d3c6aa",
      "#475258", "#e67e80", "#a7c080", "#dbbc7f",
      "#7fbbb3", "#d699b6", "#83c092", "#d3c6aa",
    },
  },
  {
    key = "nord",
    name = "Nordfox",
    aliases = "北境 深色 nord",
    mode = "dark",
    colorscheme = "nordfox",
    setup = function()
      require("nightfox").setup({})
    end,
    ansi = {
      "#2e3440", "#bf616a", "#a3be8c", "#ebcb8b",
      "#81a1c1", "#b48ead", "#88c0d0", "#d8dee9",
      "#4c566a", "#bf616a", "#a3be8c", "#ebcb8b",
      "#81a1c1", "#b48ead", "#8fbcbb", "#d8dee9",
    },
  },
  {
    key = "rose-pine",
    name = "Rosé Pine Dawn",
    aliases = "玫瑰松 晨光 浅色",
    mode = "light",
    colorscheme = "rose-pine-dawn",
    setup = function()
      require("rose-pine").setup({
        variant = "dawn",
        styles = { transparency = true },
      })
    end,
    ansi = {
      "#faf4ed", "#b4637a", "#286983", "#ea9d34",
      "#56949f", "#907aa9", "#d7827e", "#575279",
      "#cecacd", "#b4637a", "#286983", "#ea9d34",
      "#56949f", "#907aa9", "#d7827e", "#575279",
    },
  },
  {
    key = "kanagawa",
    name = "Kanagawa",
    aliases = "神奈川 深色",
    mode = "dark",
    colorscheme = "kanagawa-wave",
    setup = function()
      require("kanagawa").setup({ theme = "wave" })
    end,
    ansi = {
      "#1f1f28", "#c34043", "#76946a", "#c0a36e",
      "#7e9cd8", "#957fb8", "#6a9589", "#dcd7ba",
      "#54546d", "#e82424", "#98bb6c", "#e6c384",
      "#7fb4ca", "#938aa9", "#7aa89f", "#dcd7ba",
    },
  },
}

-- 固定主题顺序，空查询时保持这个顺序
for i, theme in ipairs(themes) do
  theme.order = i
end

-- 主题选择器的搜索评分：
--   - 连续空格归一化，纯空格不会被当成搜索词
--   - 中文/英文都支持子串和按字符顺序的模糊匹配
local function prompt_score(prompt, ordinal, order)
  prompt = vim.trim((prompt or ""):gsub("%s+", " ")):lower()
  if prompt == "" then
    return order or 0
  end

  local text = (ordinal or ""):lower()
  local score = 0

  for term in prompt:gmatch("%S+") do
    local start = text:find(term, 1, true)
    if start then
      score = score + math.min(start, 100)
    else
      local pos = 1
      for ch in term:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        local found = text:find(ch, pos, true)
        if not found then
          return -1
        end
        pos = found + #ch
      end
      score = score + 200
    end
  end

  return score
end

local function save(key)
  local f = io.open(state_file, "w")
  if f then
    f:write(key)
    f:close()
  end
end

local function saved_key()
  local f = io.open(state_file, "r")
  if not f then
    return nil
  end
  local key = f:read("*a")
  f:close()
  return key and vim.trim(key) or nil
end

local function has_terminal()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "terminal" then
      return true
    end
  end
  return false
end

function M.get(key)
  if not key then
    return nil
  end
  local needle = key:lower()
  for _, theme in ipairs(themes) do
    if theme.key == needle or theme.name:lower() == needle then
      return theme
    end
  end
  return nil
end

function M.list()
  return themes
end

function M.current()
  return current
end

function M.apply(key, opts)
  opts = opts or {}
  local theme = M.get(key) or themes[1]

  vim.o.background = theme.mode

  local ok, err = pcall(function()
    if theme.setup then
      theme.setup()
    end
    vim.cmd.colorscheme(theme.colorscheme)
  end)

  if not ok then
    vim.notify("主题应用失败：" .. tostring(err), vim.log.levels.ERROR)
    pcall(vim.cmd.colorscheme, "habamax")
    return false
  end

  -- 内置终端的 ANSI 0-15
  for i, color in ipairs(theme.ansi) do
    vim.g["terminal_color_" .. (i - 1)] = color
  end

  current = theme
  if opts.persist ~= false then
    save(theme.key)
  end

  if not opts.silent then
    vim.notify(("主题：%s（%s）"):format(theme.name, theme.mode == "light" and "浅色" or "深色"))
    if has_terminal() then
      vim.notify("已打开的终端需要重新打开才会应用新的终端配色", vim.log.levels.INFO)
    end
  end

  return true
end

function M.picker()
  local ok, pickers = pcall(require, "telescope.pickers")
  if not ok then
    vim.ui.select(themes, {
      prompt = "选择主题",
      format_item = function(theme)
        return ("%s（%s）"):format(theme.name, theme.mode == "light" and "浅色" or "深色")
      end,
    }, function(theme)
      if theme then
        M.apply(theme.key)
      end
    end)
    return
  end

  local finders = require("telescope.finders")
  local sorters = require("telescope.sorters")
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  local original_key = current and current.key or "tokyo-night"
  local confirmed = false
  local focused = false
  local preview_group = vim.api.nvim_create_augroup("ThemePreview", { clear = true })
  local timer = (vim.uv or vim.loop).new_timer()

  local current_index = 1
  for i, theme in ipairs(themes) do
    if current and theme.key == current.key then
      current_index = i
    end
  end

  local function selected_theme()
    local entry = action_state.get_selected_entry()
    return entry and entry.value or nil
  end

  local function preview_selected()
    local theme = selected_theme()
    if theme then
      M.apply(theme.key, { silent = true, persist = false })
    end
  end

  -- 稍微防抖，快速滚动时不会每个条目都重载配色
  local function schedule_preview()
    timer:stop()
    timer:start(60, 0, vim.schedule_wrap(preview_selected))
  end

  -- 第一次结果加载后，把高亮定位到当前主题
  local function focus_current(p)
    if not p.manager then
      return
    end
    for i = 1, p.manager:num_results() do
      local entry = p.manager:get_entry(i)
      if entry and entry.value and entry.value.key == original_key then
        p:set_selection(p:get_row(i))
        return
      end
    end
  end

  local picker = pickers.new({}, {
    prompt_title = "主题（移动预览，回车确认，Esc 取消）",
    default_selection_index = current_index,
    finder = finders.new_table({
      results = themes,
      entry_maker = function(theme)
        local mode = theme.mode == "light" and "浅色" or "深色"
        return {
          value = theme,
          display = string.format("%-22s %s", theme.name, mode),
          ordinal = table.concat({ theme.name, theme.key, theme.aliases or "", mode }, " "),
        }
      end,
    }),
    sorter = sorters.new({
      scoring_function = function(_, prompt, ordinal, entry)
        local order = entry and entry.value and entry.value.order
        return prompt_score(prompt, ordinal, order)
      end,
    }),
    previewer = false,
    layout_config = { width = 0.5, height = 0.6 },
    on_complete = {
      function(p)
        if focused then
          return
        end
        focused = true
        vim.schedule(function()
          focus_current(p)
        end)
      end,
    },
    attach_mappings = function(prompt_bufnr, map)
      local function confirm()
        local theme = selected_theme()
        confirmed = true
        timer:stop()
        actions.close(prompt_bufnr)
        if theme then
          M.apply(theme.key)
        else
          -- 没有匹配结果时回车，恢复原主题
          M.apply(original_key, { silent = true, persist = false })
        end
      end

      map("i", "<CR>", confirm)
      map("n", "<CR>", confirm)

      -- 只有明确上下移动候选项时才预览
      local function move(action)
        return function()
          action(prompt_bufnr)
          schedule_preview()
        end
      end

      map("i", "<C-n>", move(actions.move_selection_next))
      map("i", "<C-j>", move(actions.move_selection_next))
      map("i", "<Down>", move(actions.move_selection_next))
      map("i", "<C-p>", move(actions.move_selection_previous))
      map("i", "<C-k>", move(actions.move_selection_previous))
      map("i", "<Up>", move(actions.move_selection_previous))

      map("n", "<C-n>", move(actions.move_selection_next))
      map("n", "j", move(actions.move_selection_next))
      map("n", "<Down>", move(actions.move_selection_next))
      map("n", "<C-p>", move(actions.move_selection_previous))
      map("n", "k", move(actions.move_selection_previous))
      map("n", "<Up>", move(actions.move_selection_previous))

      return true
    end,
  })
  picker:find()

  -- 关闭时如果没有确认，恢复打开前的主题
  vim.schedule(function()
    if picker.results_win and vim.api.nvim_win_is_valid(picker.results_win) then
      vim.api.nvim_create_autocmd("WinClosed", {
        group = preview_group,
        pattern = tostring(picker.results_win),
        once = true,
        callback = function()
          timer:stop()
          if not confirmed and current and current.key ~= original_key then
            M.apply(original_key, { silent = true, persist = false })
          end
          pcall(vim.api.nvim_del_augroup_by_id, preview_group)
        end,
        desc = "取消主题预览并恢复",
      })
    end
  end)

  return picker
end

function M.setup()
  -- 首次启动没有状态文件时使用 Tokyo Night
  local key = saved_key()
  if not key or key == "" or not M.get(key) then
    key = "tokyo-night"
  end
  M.apply(key, { silent = true })

  vim.keymap.set("n", "<leader>ut", M.picker, { desc = "切换主题" })

  vim.api.nvim_create_user_command("Theme", function(opts)
    if opts.args == nil or opts.args == "" then
      M.picker()
    elseif not M.apply(opts.args) then
      vim.notify("未知主题：" .. opts.args, vim.log.levels.WARN)
    end
  end, {
    nargs = "?",
    desc = "切换主题",
    complete = function()
      local keys = {}
      for _, theme in ipairs(themes) do
        keys[#keys + 1] = theme.key
      end
      return keys
    end,
  })
end

return M
