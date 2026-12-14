-- ============================================================
-- 快捷键
--
-- 原则：
--   - 原生 Vim 键位全部保留（:w 保存、<C-w> 窗口操作等）
--   - 只新增 <leader>（空格）开头的快捷键，以及在常用模式下补充
--     少量高频操作，不覆盖 Vim 的核心功能
--   - macOS / Linux / Windows 键位完全一致
--   - 忘记快捷键时按 <leader>? 打开快捷键帮助面板
-- ============================================================
local map = vim.keymap.set

-- 带描述的封装，方便 which-key 和 Telescope 展示
local function set(mode, lhs, rhs, desc)
  map(mode, lhs, rhs, { noremap = true, silent = true, desc = desc })
end

-- ---------- 保存 / 退出 ----------
set("n", "<leader>w", "<cmd>write<cr>", "保存文件")
set("n", "<leader>W", "<cmd>wall<cr>", "保存所有文件")
set("n", "<leader>q", "<cmd>quit<cr>", "退出当前窗口")
set("n", "<leader>Q", "<cmd>quitall!<cr>", "强制退出全部")

-- 清除搜索高亮（Vim 原生 <Esc> 在普通模式没有功能）
set("n", "<Esc>", "<cmd>nohlsearch<cr>", "清除搜索高亮")

-- ---------- 分屏 ----------
-- 原生的 <C-w> 系列全部可用，这里提供更顺手的 leader 版本
set("n", "<leader>sv", "<C-w>v", "垂直分屏")
set("n", "<leader>sh", "<C-w>s", "水平分屏")
set("n", "<leader>sc", "<C-w>c", "关闭当前分屏")
set("n", "<leader>so", "<C-w>o", "只保留当前分屏")
set("n", "<leader>se", "<C-w>=", "均分分屏")

-- ---------- 窗口间移动 ----------
set("n", "<C-h>", "<C-w>h", "移动到左侧窗口")
set("n", "<C-j>", "<C-w>j", "移动到下方窗口")
set("n", "<C-k>", "<C-w>k", "移动到上方窗口")
set("n", "<C-l>", "<C-w>l", "移动到右侧窗口")

-- 窗口大小（拖动窗口时布局也会自动均衡，见 autocmds.lua）
set("n", "<C-Up>", "<cmd>resize +2<cr>", "增加窗口高度")
set("n", "<C-Down>", "<cmd>resize -2<cr>", "减少窗口高度")
set("n", "<C-Left>", "<cmd>vertical resize -2<cr>", "减少窗口宽度")
set("n", "<C-Right>", "<cmd>vertical resize +2<cr>", "增加窗口宽度")

-- ---------- 缓冲区 ----------
-- 使用 Vim 惯例的 [ ] 前缀，而不是覆盖 Tab
set("n", "]b", "<cmd>bnext<cr>", "下一个缓冲区")
set("n", "[b", "<cmd>bprevious<cr>", "上一个缓冲区")
set("n", "<leader>bd", "<cmd>bdelete<cr>", "关闭当前缓冲区")
set("n", "<leader>bl", "<cmd>ls<cr>", "列出所有缓冲区")
set("n", "<leader>bo", function()
  local current = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if buf ~= current and vim.bo[buf].buflisted then
      vim.cmd("bdelete " .. buf)
    end
  end
end, "关闭其他缓冲区")

-- ---------- 行操作（仅在可视模式添加，不影响普通模式） ----------
set("v", "J", ":m '>+1<CR>gv=gv", "选中行下移")
set("v", "K", ":m '<-2<CR>gv=gv", "选中行上移")
set("v", "<", "<gv", "向左缩进并保持选择")
set("v", ">", ">gv", "向右缩进并保持选择")

-- ---------- 搜索 / 翻页后居中 ----------
set("n", "n", "nzzzv", "下一个匹配并居中")
set("n", "N", "Nzzzv", "上一个匹配并居中")
set("n", "<C-d>", "<C-d>zz", "向下翻页并居中")
set("n", "<C-u>", "<C-u>zz", "向上翻页并居中")

-- ---------- 实用开关 ----------
set("n", "<leader>z", "<cmd>setlocal spell!<cr>", "切换拼写检查")
set("n", "<F1>", "<cmd>help<cr>", "打开 Vim 帮助")

-- ---------- 插件管理器 / 工具管理 ----------
set("n", "<leader>l", "<cmd>Lazy<cr>", "Lazy 插件管理器")
set("n", "<leader>M", "<cmd>Mason<cr>", "Mason LSP/工具管理器")
set("n", "<leader>ch", "<cmd>checkhealth<cr>", "健康检查")
