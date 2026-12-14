-- ============================================================
-- 基础选项（跨平台通用）
-- ============================================================
local opt = vim.opt

-- ---------- 界面 ----------
opt.number = true                -- 显示行号
opt.relativenumber = true        -- 相对行号（Vim 习惯，便于跳转）
opt.cursorline = true            -- 高亮当前行
opt.signcolumn = "yes"           -- 常驻符号列，避免 LSP/Git 标记导致内容抖动
opt.termguicolors = true         -- 24 位真彩色（Tokyo Night 需要）
opt.mouse = "a"                  -- 所有模式启用鼠标
opt.wrap = false                 -- 不折行
opt.scrolloff = 8                -- 光标上下保留 8 行
opt.sidescrolloff = 8
opt.showcmd = true               -- 状态栏显示未完成的命令
opt.cmdheight = 1
opt.laststatus = 2               -- 每个窗口都有状态栏，便于分屏时区分文件
opt.splitright = true            -- 垂直分屏在右侧打开
opt.splitbelow = true            -- 水平分屏在下方打开
opt.pumheight = 12               -- 补全菜单最多显示 12 项

-- Neovim 0.11+ 支持全局浮动窗口边框
if vim.fn.exists("+winborder") == 1 then
  opt.winborder = "rounded"
end

-- ---------- 编辑 ----------
opt.expandtab = true             -- Tab 转空格
opt.tabstop = 4
opt.shiftwidth = 4               -- 默认 4 空格；特定文件类型在 autocmds.lua 中覆盖
opt.softtabstop = 4
opt.smartindent = true
opt.autoindent = true
opt.breakindent = true           -- 折行时保持缩进
opt.completeopt = "menu,menuone,noselect" -- nvim-cmp 推荐值

-- ---------- 搜索 ----------
opt.ignorecase = true
opt.smartcase = true             -- 包含大写时区分大小写
opt.incsearch = true
opt.hlsearch = true

-- ---------- 文件与历史 ----------
local undodir = vim.fn.stdpath("state") .. "/undo"
vim.fn.mkdir(undodir, "p")
opt.undofile = true              -- 持久化撤销历史
opt.undodir = undodir
opt.backup = false
opt.writebackup = false
opt.swapfile = true
opt.confirm = true               -- 退出时提示保存
opt.history = 1000

-- ---------- 系统剪贴板 ----------
-- macOS/Windows 开箱即用；Linux 需要安装 xclip 或 wl-clipboard
opt.clipboard = "unnamedplus"

-- ---------- 响应速度 ----------
opt.updatetime = 250
opt.timeoutlen = 400
