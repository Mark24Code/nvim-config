-- ============================================================
-- which-key 菜单中文补充
--
-- which-key 自带的「书签（' 和 `）」和「寄存器（"）」菜单是插件动态
-- 生成的，说明文字写死在插件里（英文），普通 spec 覆盖不到。
-- 这里：
--   1. 把菜单入口（' ` " Ctrl-r）改成中文
--   2. 给书签 / 寄存器的每个条目换成中文说明
-- ============================================================
local M = {}

M.spec = {
  { "'", desc = "书签 / 标记", mode = "n" },
  { "`", desc = "书签 / 标记", mode = "n" },
  { "g'", desc = "书签 / 标记", mode = "n" },
  { "g`", desc = "书签 / 标记", mode = "n" },
  { '"', desc = "寄存器", mode = { "n", "x" } },
  { "<C-r>", desc = "寄存器", mode = { "i", "c" } },
}

local mark_labels = {
  ["^"] = "上次退出插入模式的位置",
  ["."] = "当前文件上次修改的位置",
  ['"'] = "上次离开的缓冲区",
  ["0"] = "上次编辑的文件",
  ["'"] = "从当前文件跳走前的行",
  ["`"] = "从当前文件跳走前的位置",
  ["["] = "上次修改 / 复制内容的开头",
  ["]"] = "上次修改 / 复制内容的结尾",
  ["<lt>"] = "上次可视选区的开头",
  [">"] = "上次可视选区的结尾",
  ["<"] = "上次可视选区的开头",
}

local register_labels = {
  ['"'] = "上次删除 / 修改 / 复制的内容",
  ["0"] = "上次复制的内容",
  ["-"] = "不足一行的删除 / 修改内容",
  ["."] = "上次插入的文本",
  ["%"] = "当前文件名",
  [":"] = "最近执行的命令",
  ["#"] = "备用缓冲区",
  ["="] = "表达式计算结果",
  ["+"] = "与系统剪贴板同步",
  ["*"] = "与选区剪贴板同步",
  ["_"] = "黑洞寄存器（丢弃）",
  ["/"] = "上次搜索内容",
}

-- 给插件的 expand() 结果补上中文说明
local function patch(name, labels, fallback)
  local ok, plugin = pcall(require, "which-key.plugins." .. name)
  if not ok or type(plugin) ~= "table" or type(plugin.expand) ~= "function" then
    return
  end

  local original = plugin.expand
  plugin.expand = function(...)
    local items = original(...)
    for _, item in ipairs(items or {}) do
      if type(item) == "table" then
        local label = item.key and labels[item.key]
        if label then
          item.desc = label
        elseif fallback and item.desc then
          item.desc = fallback(item.desc)
        end
      end
    end
    return items
  end
end

function M.setup()
  local ok, wk = pcall(require, "which-key")
  if ok then
    pcall(wk.add, M.spec)
  end

  patch("marks", mark_labels, function(desc)
    return (desc:gsub("^file: ", "文件："))
  end)
  patch("registers", register_labels)
end

return M
