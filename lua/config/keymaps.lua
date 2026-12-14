-- ============================================================
-- 快捷键
--
-- 原则：
--   - 原生 Vim 键位全部保留（:w 保存、<C-w> 窗口操作等）
--   - 空格菜单只放常用入口（见 config/menu.lua）：
--       空格 e  目录树        空格 f  搜索替换
--       空格 g  Git 与分支    空格 l  插件管理
--       空格 t  终端          空格 r  重载配置
--       空格 w/W/q/Q  保存 / 退出
--   - 分屏、缓冲区、主题、代码操作等其余功能统一用 : 命令
--     （:Commands 查看全部命令，:KeymapHelp 查看完整键位）
--   - macOS / Linux / Windows 键位完全一致
-- ============================================================
local map = vim.keymap.set

-- 带描述的封装，方便 which-key 和 Telescope 展示
local function set(mode, lhs, rhs, desc)
  map(mode, lhs, rhs, { noremap = true, silent = true, desc = desc })
end

-- ---------- 保存 / 退出（菜单底部单独一行） ----------
set("n", "<leader>w", "<cmd>write<cr>", "保存文件")
set("n", "<leader>W", "<cmd>wall<cr>", "保存所有文件")
set("n", "<leader>q", "<cmd>quit<cr>", "退出当前窗口")
set("n", "<leader>Q", "<cmd>quitall!<cr>", "强制退出全部")

-- ---------- 插件管理 ----------
set("n", "<leader>l", "<cmd>Lazy<cr>", "插件管理")

-- 清除搜索高亮；普通模式按 Esc 时也确保切回英文输入法
-- （插入模式按 Esc 由 ime.lua 的 InsertLeave 处理）
set("n", "<Esc>", function()
  vim.cmd("nohlsearch")
  local ok, ime = pcall(require, "config.ime")
  if ok and type(ime) == "table" and ime.to_english then
    ime.to_english()
  end
end, "清除搜索高亮 / 切回英文输入法")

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
-- 关闭当前 / 其他缓冲区用 :bd 和 :BufOnly
set("n", "]b", "<cmd>bnext<cr>", "下一个缓冲区")
set("n", "[b", "<cmd>bprevious<cr>", "上一个缓冲区")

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
set("n", "<F1>", "<cmd>help<cr>", "打开 Vim 帮助")
