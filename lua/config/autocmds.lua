-- ============================================================
-- 自动命令
-- ============================================================
local augroup = vim.api.nvim_create_augroup("UserAutocmds", { clear = true })

-- 窗口大小变化（拖拽缩放）时，自动均衡所有分屏
-- 这样布局会跟随窗口尺寸自适应
vim.api.nvim_create_autocmd("VimResized", {
  group = augroup,
  callback = function()
    vim.cmd("tabdo wincmd =")
  end,
  desc = "窗口缩放后均衡分屏",
})

-- 外部修改文件后自动重新读取
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold" }, {
  group = augroup,
  command = "checktime",
  desc = "自动读取磁盘上的文件变更",
})

-- ---------- 不同语言的缩进习惯 ----------
-- Web / 配置类文件：2 空格
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = {
    "javascript", "javascriptreact", "typescript", "typescriptreact",
    "vue", "svelte", "json", "jsonc", "yaml", "html", "css", "scss",
    "lua", "graphql", "markdown", "xml",
  },
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.softtabstop = 2
  end,
  desc = "2 空格缩进",
})

-- Go / Makefile：使用 Tab（由 gofmt / gopls 决定）
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "go", "gomod", "make", "makefile" },
  callback = function()
    vim.opt_local.expandtab = false
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.softtabstop = 4
  end,
  desc = "Go/Makefile 使用 Tab 缩进",
})

-- Python：4 空格
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = "python",
  callback = function()
    vim.opt_local.expandtab = true
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.softtabstop = 4
  end,
  desc = "Python 4 空格缩进",
})

-- 启动时自动打开文件树
-- 只在「没有打开具体文件」时打开：
--   nvim            → 打开文件树并聚焦
--   nvim .          → 打开文件树并定位到该目录
--   nvim file.txt   → 不打开（直接编辑文件）
--   git commit 等   → 不打开（参数里有文件）
vim.api.nvim_create_autocmd("VimEnter", {
  group = augroup,
  callback = function()
    local argc = vim.fn.argc()
    local dir

    if argc == 0 then
      dir = vim.fn.getcwd()
    elseif argc == 1 and vim.fn.isdirectory(vim.fn.argv(0)) == 1 then
      -- nvim . 或 nvim 某个目录：此时窗口里是 netrw 的目录列表，
      -- 先换成空缓冲区，稍后由文件树代替它
      dir = vim.fn.fnamemodify(vim.fn.argv(0), ":p")
      local buf = vim.api.nvim_get_current_buf()
      vim.cmd("enew")
      if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "" then
        vim.cmd("bwipeout! " .. buf)
      end
    else
      -- 打开了文件，或 git commit / 管道输入等，保持原样
      return
    end

    -- 当前是空的无名缓冲区才打开（避免和 dashboard 类插件冲突）
    local buf = vim.api.nvim_get_current_buf()
    if vim.api.nvim_buf_get_name(buf) ~= "" or vim.bo[buf].buftype ~= "" then
      return
    end
    -- 延后一拍，等启动流程走完再加载 neo-tree
    -- 用 Lua API 而不是 :Neotree 命令，路径里带空格也没问题
    vim.schedule(function()
      local ok = pcall(function()
        require("lazy").load({ plugins = { "neo-tree.nvim" } })
        require("neo-tree.command").execute({ action = "focus", dir = dir })
      end)
      if not ok then
        vim.notify("打开文件树失败，请检查 neo-tree 插件", vim.log.levels.WARN)
      end
    end)
  end,
  desc = "启动时打开文件树",
})

-- 复制文本时短暂高亮，便于确认复制范围
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup,
  callback = function()
    if vim.hl and vim.hl.on_yank then
      vim.hl.on_yank({ timeout = 150 })
    end
  end,
  desc = "复制高亮",
})
