-- ============================================================
-- 语法高亮：nvim-treesitter（main 分支，需要 Neovim >= 0.12）
--
-- tree-sitter CLI 由 config/bootstrap.lua 自动安装；
-- 还需要本机有 C 编译器（macOS 的 Xcode Command Line Tools、
-- Linux 的 build-essential、Windows 的 MSVC Build Tools）。
-- ============================================================
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- treesitter 不支持懒加载
    build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      ts.setup({})

      -- 首次启动时自动下载并编译这些语言的语法解析器
      local parsers = {
        -- 编辑器自身
        "lua", "vim", "vimdoc", "query", "regex",
        -- 通用文本
        "markdown", "markdown_inline", "bash", "dockerfile", "diff",
        "gitcommit", "gitignore", "json", "yaml", "toml", "html", "css", "sql",
        -- 常用编程语言
        "javascript", "typescript", "tsx", "python", "go", "gomod", "gowork",
        "rust", "c", "cpp", "java", "php", "ruby", "vue",
      }

      local function install_parsers()
        pcall(ts.install, parsers)
      end

      if vim.fn.executable("tree-sitter") == 1 then
        install_parsers()
      else
        -- 系统还没有 tree-sitter CLI：等 bootstrap 安装完成后再继续
        vim.api.nvim_create_autocmd("User", {
          pattern = "NvimBootstrapTreeSitterReady",
          once = true,
          callback = install_parsers,
          desc = "tree-sitter CLI 安装完成后安装解析器",
        })
      end

      -- 为所有能识别的文件类型启用 Treesitter 高亮
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("TreesitterStart", { clear = true }),
        callback = function(ev)
          -- 没有安装对应 parser 时静默跳过
          pcall(vim.treesitter.start, ev.buf)
        end,
      })
    end,
  },
}
