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
