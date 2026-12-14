-- ============================================================
-- 命令行入口
--
-- 空格菜单只保留 VSCode 侧栏式的六个常用入口：
--   目录树、搜索替换、Git 与分支、插件管理、终端、重载配置。
-- 其余功能统一通过 : 命令使用，避免菜单膨胀。
--
-- 输入 :Commands 可以打开命令面板，搜索全部命令。
-- 输入 :KeymapHelp 可以打开可搜索的中文快捷键列表。
-- ============================================================
local M = {}

local function command(name, fn, desc)
  vim.api.nvim_create_user_command(name, fn, { desc = desc })
end

local function telescope(picker)
  return function()
    require("telescope.builtin")[picker]()
  end
end

local function format_buffer()
  local clients = vim.lsp.get_clients({
    bufnr = 0,
    method = "textDocument/formatting",
  })
  if #clients == 0 then
    vim.notify("当前语言服务器不支持格式化", vim.log.levels.WARN)
    return
  end
  vim.lsp.buf.format({ async = true })
end

function M.setup()
  -- ---------- 搜索 ----------
  command("Find", function()
    require("config.quick_open").open()
  end, "快速打开文件（: 行号、@ 符号）")
  command("Grep", telescope("live_grep"), "全局搜索内容")
  command("GrepWord", telescope("grep_string"), "搜索光标下的单词")
  command("Recent", telescope("oldfiles"), "最近打开的文件")
  command("Buffers", telescope("buffers"), "查找已打开的缓冲区")
  command("HelpTags", telescope("help_tags"), "查找 Vim 帮助")
  command("Diagnostics", telescope("diagnostics"), "项目诊断列表")
  command("Symbols", telescope("lsp_document_symbols"), "当前文件符号")
  command("WorkspaceSymbols", telescope("lsp_workspace_symbols"), "整个项目符号")
  command("Commands", telescope("commands"), "命令面板（类似 VSCode Ctrl+Shift+P）")
  command("ResumeSearch", telescope("resume"), "继续上一次搜索")
  command("Keymaps", telescope("keymaps"), "全部按键（原始英文列表）")
  command("KeymapHelp", function()
    require("config.keymap_help").open()
  end, "快捷键帮助（中文搜索）")

  -- ---------- 编辑 ----------
  command("BufOnly", function()
    local current = vim.api.nvim_get_current_buf()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if buf ~= current and vim.bo[buf].buflisted then
        vim.cmd("bdelete " .. buf)
      end
    end
  end, "关闭其他缓冲区")

  command("Spell", function()
    vim.opt_local.spell = not vim.opt_local.spell:get()
  end, "切换拼写检查")

  -- ---------- 代码（LSP） ----------
  command("Format", format_buffer, "格式化当前文件")
  command("Rename", function()
    vim.lsp.buf.rename()
  end, "重命名符号")
  command("CodeAction", function()
    vim.lsp.buf.code_action()
  end, "代码操作")
  command("DiagLine", function()
    vim.diagnostic.open_float()
  end, "查看当前行诊断")
end

return M
