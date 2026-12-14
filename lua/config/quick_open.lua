-- ============================================================
-- VSCode 风格的快速打开（绑定 <C-p> 和 <leader>ff）
--
--   直接输入       按文件名查找（和原来一样）
--   :42            回车跳转到当前文件的第 42 行
--   @函数名        搜索当前文件的函数、类、变量等符号
--
-- 输入 @ 后自动切换到符号搜索；没有 LSP 时用 treesitter 兜底
-- 在文件树等侧栏里按 <C-p> 时，符号搜索会定位到最近编辑的代码文件
-- 全文搜索仍然是 <leader>fg（和原来一样）
-- ============================================================
local M = {}

-- 这些文件类型的缓冲区不是“代码文件”，不能用来搜符号
local special_filetypes = {
  ["neo-tree"] = true,
  ["TelescopePrompt"] = true,
  ["TelescopeResults"] = true,
  ["NvimTree"] = true,
  ["lazy"] = true,
  ["mason"] = true,
  ["toggleterm"] = true,
  ["gitgraph"] = true,
  ["help"] = true,
}

-- 读取当前输入框里的文字（不含提示符前缀）
local function prompt_text(prompt_bufnr)
  local action_state = require("telescope.actions.state")
  local ok, picker = pcall(action_state.get_current_picker, prompt_bufnr)
  if ok and picker and picker._get_prompt then
    local ok2, line = pcall(picker._get_prompt, picker)
    if ok2 and type(line) == "string" then
      return line
    end
  end
  return action_state.get_current_line() or ""
end

local function usable_buffer(bufnr)
  return type(bufnr) == "number"
    and bufnr > 0
    and vim.api.nvim_buf_is_valid(bufnr)
    and vim.bo[bufnr].buftype == ""
    and vim.bo[bufnr].filetype ~= ""
    and not special_filetypes[vim.bo[bufnr].filetype]
    and vim.api.nvim_buf_get_name(bufnr) ~= ""
end

-- @ 搜索哪个文件：优先打开文件列表时所在的窗口，
-- 其次是其它窗口里可见的代码文件（例如光标在左侧文件树上），
-- 最后是最近用过的代码文件
local function find_symbol_target(picker)
  if picker and picker.original_win_id and vim.api.nvim_win_is_valid(picker.original_win_id) then
    local buf = vim.api.nvim_win_get_buf(picker.original_win_id)
    if usable_buffer(buf) then
      return buf
    end
  end

  local alt = vim.fn.bufnr("#")
  if usable_buffer(alt) then
    return alt
  end

  local function lastused(buf)
    local info = vim.fn.getbufinfo(buf)[1]
    return info and info.lastused or 0
  end

  -- 任意窗口（包括其它标签页）里显示着的代码文件
  local best, best_used = nil, -1
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if usable_buffer(buf) and lastused(buf) > best_used then
      best, best_used = buf, lastused(buf)
    end
  end
  if best then
    return best
  end

  -- 隐藏着的缓冲区：按最近使用时间取最新的
  for _, info in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
    if usable_buffer(info.bufnr) and info.lastused > best_used then
      best, best_used = info.bufnr, info.lastused
    end
  end
  return best
end

local function window_for(bufnr)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_buf(win) == bufnr then
      return win
    end
  end
end

-- 一个空的、没有名字的普通窗口（例如启动时右侧那个空缓冲区）
local function empty_window()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if
      vim.bo[buf].buftype == ""
      and vim.bo[buf].filetype == ""
      and vim.api.nvim_buf_get_name(buf) == ""
    then
      return win
    end
  end
end

local function has_lsp_symbols(bufnr)
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if client:supports_method("textDocument/documentSymbol") then
      return true
    end
  end
  return false
end

-- 在目标文件所在的窗口里打开符号列表：优先 LSP，没有 LSP 时退回 treesitter
local function open_symbols(query, bufnr, win)
  if win and vim.api.nvim_win_is_valid(win) then
    if vim.api.nvim_win_get_buf(win) ~= bufnr then
      local shown = pcall(vim.api.nvim_win_set_buf, win, bufnr)
      if not shown then
        win = nil
      end
    end
    if win then
      pcall(vim.api.nvim_set_current_win, win)
    end
  end

  local picker_opts = { default_text = query, bufnr = bufnr }
  if win then
    picker_opts.winnr = win
  end

  local builtin = require("telescope.builtin")
  local ok, err = pcall(function()
    if has_lsp_symbols(bufnr) then
      builtin.lsp_document_symbols(picker_opts)
    else
      builtin.treesitter(picker_opts)
    end
  end)
  if not ok then
    vim.notify("当前文件不支持符号搜索：" .. tostring(err), vim.log.levels.WARN)
  end
end

-- 输入框是 :行号 时跳转，返回 true 表示已处理
local function jump_to_line(prompt_bufnr)
  local lnum = tonumber(prompt_text(prompt_bufnr):match("^%s*:(%d+)%s*$"))
  if not lnum then
    return false
  end

  local actions = require("telescope.actions")
  pcall(actions.close, prompt_bufnr)

  local max = vim.api.nvim_buf_line_count(0)
  vim.api.nvim_win_set_cursor(0, { math.max(1, math.min(lnum, max)), 0 })
  vim.cmd("normal! zz")
  return true
end

local function find_command(opts)
  if vim.fn.executable("rg") == 1 then
    local cmd = { "rg", "--files", "--color", "never" }
    if opts.hidden then
      table.insert(cmd, "--hidden")
    end
    if opts.no_ignore then
      table.insert(cmd, "--no-ignore")
    end
    return cmd
  elseif vim.fn.executable("fd") == 1 then
    return { "fd", "--type", "f", "--color", "never" }
  elseif vim.fn.executable("find") == 1 and vim.fn.has("win32") == 0 then
    return { "find", ".", "-type", "f" }
  elseif vim.fn.executable("where") == 1 then
    return { "where", "/r", ".", "*" }
  end
end

function M.open(opts)
  local conf = require("telescope.config").values
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local make_entry = require("telescope.make_entry")
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  -- 沿用 telescope 里 find_files 的配置（隐藏文件、忽略规则等）
  local find_files_conf = require("telescope.config").pickers.find_files or {}
  opts = vim.tbl_deep_extend("force", {}, find_files_conf, opts or {})

  local cmd = find_command(opts)
  if not cmd then
    vim.notify("需要安装 ripgrep / fd / find 才能查找文件", vim.log.levels.ERROR)
    return
  end

  opts.entry_maker = opts.entry_maker or make_entry.gen_from_file(opts)

  pickers
    .new(opts, {
      prompt_title = "快速打开（: 行号   @ 函数）",
      finder = finders.new_oneshot_job(cmd, opts),
      previewer = conf.grep_previewer(opts),
      sorter = conf.file_sorter(opts),
      attach_mappings = function(prompt_bufnr, map)
        -- 回车：:行号 直接跳转，否则按正常方式打开文件
        map({ "i", "n" }, "<CR>", function(bufnr)
          if jump_to_line(bufnr) then
            return
          end
          actions.select_default(bufnr)
        end)

        -- 输入 @ 时，切换到符号搜索；找不到可搜索的文件就留在文件列表里
        local switching = false
        local warned = false
        vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, {
          buffer = prompt_bufnr,
          callback = function()
            vim.schedule(function()
              if switching or not vim.api.nvim_buf_is_valid(prompt_bufnr) then
                return
              end
              local text = prompt_text(prompt_bufnr)
              if text:sub(1, 1) ~= "@" then
                warned = false
                return
              end

              local ok_picker, picker = pcall(action_state.get_current_picker, prompt_bufnr)
              local target = ok_picker and find_symbol_target(picker) or nil
              local target_win = target and (window_for(target) or empty_window())

              if not target or not target_win then
                -- 没有代码文件可搜索：先别关面板，提示一下
                if not warned then
                  warned = true
                  vim.notify("先打开一个代码文件，再输入 @ 搜索函数", vim.log.levels.INFO)
                end
                return
              end

              switching = true
              local query = text:sub(2)
              pcall(actions.close, prompt_bufnr)
              vim.schedule(function()
                open_symbols(query, target, target_win)
              end)
            end)
          end,
        })

        return true
      end,
    })
    :find()
end

return M
