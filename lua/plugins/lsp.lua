-- ============================================================
-- LSP：打开任意语言文件时自动加载对应语言服务器
--
-- Mason 会在首次启动时自动安装下面列出的语言服务器。
-- 装好后，打开对应类型的文件即自动启用，无需手动操作。
--
-- 中文本地化：
--   lua_ls  通过 --locale=zh-cn 显示中文诊断和文档
--   ts_ls   通过 init_options.locale = "zh-CN" 显示中文诊断
--   pyright、gopls、rust_analyzer、clangd 等目前只有英文诊断
--
-- 想添加其他语言时：
--   1. 执行 :LspInstall <服务器名>，或 :Mason 搜索安装
--   2. 在本文件 ensure_installed 中补上名字
-- ============================================================

-- C / C++：Xcode 与 Homebrew LLVM 都自带 clangd。
-- 系统已有 clangd 时直接使用，避免重复下载约 100MB。
local system_clangd = "/opt/homebrew/opt/llvm/bin/clangd"
local has_clangd = vim.fn.executable(system_clangd) == 1 or vim.fn.executable("clangd") == 1

-- SQL：系统已有 sqls 时直接使用（预编译二进制），否则交给 Mason
local has_sqls = vim.fn.executable("sqls") == 1

local ensure_installed = {
  -- Lua / Vim
  "lua_ls",
  -- Web 前端
  "ts_ls", "html", "cssls", "tailwindcss", "emmet_ls",
  -- 后端
  "pyright", "gopls", "rust_analyzer",
  "intelephense", "ruby_lsp",
  -- 配置 / 脚本 / 数据
  "jsonls", "yamlls", "bashls", "dockerls", "marksman",
}

if not has_clangd then
  table.insert(ensure_installed, "clangd")
end
if not has_sqls then
  table.insert(ensure_installed, "sqls")
end

return {
  {
    "neovim/nvim-lspconfig",
    lazy = false,
    config = function()
      -- ---------------- 诊断显示 ----------------
      vim.diagnostic.config({
        virtual_text = { spacing = 4, prefix = "●" },
        severity_sort = true,
        float = { border = "rounded", source = true },
        underline = true,
        signs = true,
        update_in_insert = false, -- 插入模式下不刷新诊断，避免干扰输入
      })

      -- ---------------- 补全能力 ----------------
      -- 把 nvim-cmp 的 capabilities 注入所有 LSP 客户端（片段、文档补全等）
      local ok, cmp_lsp = pcall(require, "cmp_nvim_lsp")
      local capabilities = ok and cmp_lsp.default_capabilities()
        or vim.lsp.protocol.make_client_capabilities()
      vim.lsp.config("*", { capabilities = capabilities })

      -- ---------------- 各语言服务器配置 ----------------
      -- Lua：识别 Neovim 的 vim 全局变量；诊断/文档使用简体中文
      vim.lsp.config("lua_ls", {
        cmd = { "lua-language-server", "--locale=zh-cn" },
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            diagnostics = { globals = { "vim" } },
            workspace = { checkThirdParty = false },
            telemetry = { enable = false },
          },
        },
      })

      -- Python
      vim.lsp.config("pyright", {
        settings = {
          python = {
            analysis = {
              autoSearchPaths = true,
              diagnosticMode = "openFilesOnly",
              useLibraryCodeForTypes = true,
              typeCheckingMode = "basic",
            },
          },
        },
      })

      -- Go
      vim.lsp.config("gopls", {
        settings = {
          gopls = {
            completeUnimported = true,
            usePlaceholders = true,
            staticcheck = true,
            analyses = { unusedparams = true },
          },
        },
      })

      -- C / C++：优先使用系统 clangd（Homebrew LLVM 版本较新）
      local clangd_bin = system_clangd
      if vim.fn.executable(clangd_bin) ~= 1 then
        clangd_bin = vim.fn.exepath("clangd")
      end
      if clangd_bin ~= "" then
        vim.lsp.config("clangd", {
          cmd = {
            clangd_bin,
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--completion-style=detailed",
          },
        })
        if vim.fn.executable(clangd_bin) == 1 then
          vim.lsp.enable("clangd")
        end
      end

      -- SQL：使用系统预编译的 sqls 时，允许在任意目录单独打开 .sql 文件
      vim.lsp.config("sqls", {
        root_dir = function(bufnr, on_dir)
          local root = vim.fs.root(bufnr, { "config.yml", ".git" })
          on_dir(root or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":p:h"))
        end,
      })
      if has_sqls then
        vim.lsp.enable("sqls")
      end

      -- Java：Mason 当前版本的下载地址失效，改用系统安装的 jdtls
      -- macOS: brew install jdtls（会同时安装新版 JDK）
      -- jdtls 需要 Java 25+，这里在 macOS 上指向 Homebrew 的 JDK
      if vim.fn.executable("jdtls") == 1 then
        local jdk_home
        for _, dir in ipairs({ "/opt/homebrew/opt/openjdk", "/usr/local/opt/openjdk" }) do
          if vim.fn.isdirectory(dir) == 1 then
            jdk_home = dir
            break
          end
        end
        if jdk_home then
          vim.lsp.config("jdtls", {
            cmd_env = {
              JAVA_HOME = jdk_home,
              PATH = jdk_home .. "/bin:" .. (vim.env.PATH or ""),
            },
          })
        end
        vim.lsp.enable("jdtls")
      end

      -- TypeScript / JavaScript / TSX / JSX：诊断信息使用简体中文
      -- typescript-language-server 会把 locale 传给 tsserver
      vim.lsp.config("ts_ls", {
        filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
        init_options = { hostInfo = "neovim", locale = "zh-CN" },
      })

      -- ---------------- LSP 快捷键 ----------------
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
        callback = function(ev)
          local function m(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
          end

          m("gd", vim.lsp.buf.definition, "跳转到定义")
          m("gD", vim.lsp.buf.declaration, "跳转到声明")
          m("K", vim.lsp.buf.hover, "查看文档")
          m("<leader>rn", vim.lsp.buf.rename, "重命名符号")
          m("<leader>ca", vim.lsp.buf.code_action, "代码操作")
          m("<leader>cd", vim.diagnostic.open_float, "查看当前行诊断")
          m("[d", function() vim.diagnostic.jump({ count = -1 }) end, "上一条诊断")
          m("]d", function() vim.diagnostic.jump({ count = 1 }) end, "下一条诊断")
          m("<leader>cf", function()
            local clients = vim.lsp.get_clients({ bufnr = ev.buf, method = "textDocument/formatting" })
            if #clients == 0 then
              vim.notify("当前语言服务器不支持格式化", vim.log.levels.WARN)
              return
            end
            vim.lsp.buf.format({ async = true })
          end, "格式化代码")
        end,
      })
    end,
  },

  -- Mason：语言服务器 / 工具包管理器
  {
    "mason-org/mason.nvim",
    lazy = false,
    opts = {
      ui = {
        border = "rounded",
        width = 0.6,
        height = 0.7,
      },
    },
  },

  -- 自动安装并启用 LSP
  {
    "mason-org/mason-lspconfig.nvim",
    lazy = false,
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig" },
    opts = {
      ensure_installed = ensure_installed,
    },
  },
}
