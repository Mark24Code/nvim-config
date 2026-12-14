-- ============================================================
-- Neovim 配置入口
--
-- 设计目标：
--   1. 跨平台：macOS / Linux / Windows 使用同一套键位和体验
--   2. 贴近原生 Vim：不抢占常用按键，学习成本最小
--   3. 开箱即用：插件、LSP、Treesitter、补全自动安装
--
-- 要求：Neovim >= 0.12（新版 nvim-treesitter 的要求）
-- ============================================================

-- leader 必须在加载插件前设置
-- 空格作为 leader 是目前 Neovim 社区的标准做法，且不影响原生键位
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- 使用 Neovim 内置的 Lua 模块加载器，提升启动速度
vim.loader.enable()

require("config.options")
require("config.autocmds")
require("config.keymaps")
require("config.commands").setup()
require("config.ime")
require("config.reload").setup()
require("config.menu").setup()

-- ------------------------------------------------------------
-- lazy.nvim 引导：首次启动自动克隆插件管理器
-- ------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "lazy.nvim 安装失败，请检查网络或 git 是否可用。\n", "ErrorMsg" },
    }, true, {})
    return
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = { { import = "plugins" } },
  -- 安装插件时的临时配色
  install = { colorscheme = { "tokyonight", "habamax" } },
  checker = { enabled = false },
  change_detection = { notify = false },
  ui = { border = "rounded" },
})

-- 主题：Neovim 配色 + 内置终端 ANSI 调色板
require("config.theme").setup()

-- 自动检查并安装系统依赖（tree-sitter、ripgrep、字体、输入法工具）
-- 只在新机器首次启动时实际下载，已存在则直接跳过
require("config.bootstrap").setup()
