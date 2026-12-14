-- ============================================================
-- 系统依赖自动引导
--
-- 新机器上只要装好 Neovim 0.12+ 并放入本配置，首次启动会后台检查并
-- 自动补齐：tree-sitter CLI、ripgrep、Nerd Font、中文输入法切换工具。
--
-- 原则：
--   - 不阻塞启动，安装任务异步执行
--   - 已存在就跳过；失败 6 小时内不重复尝试
--   - 所有命令和输出写入 :NvimBootstrap 日志
--   - 可用 vim.g.bootstrap = false 关闭
--
-- 手动重试：:NvimBootstrap
-- 日志位置：stdpath("log")/bootstrap.log
-- ============================================================
local M = {}

local uv = vim.uv or vim.loop
local is_win = vim.fn.has("win32") == 1
local is_mac = vim.fn.has("mac") == 1
local is_linux = not is_win and not is_mac

local state_dir = vim.fn.stdpath("state") .. "/bootstrap"
local log_path = vim.fn.stdpath("log") .. "/bootstrap.log"
vim.fn.mkdir(state_dir, "p")
vim.fn.mkdir(vim.fn.stdpath("log"), "p")

local local_bin = is_win
    and ((vim.env.LOCALAPPDATA or ((vim.env.USERPROFILE or "") .. "\\AppData\\Local")) .. "\\nvim\\bin")
  or ((vim.env.HOME or "") .. "/.local/bin")
local path_sep = is_win and ";" or ":"

local function log(msg)
  local f = io.open(log_path, "a")
  if f then
    f:write(os.date("[%Y-%m-%d %H:%M:%S] ") .. msg .. "\n")
    f:close()
  end
end

local function notify(msg, level)
  vim.notify("[nvim 引导] " .. msg, level or vim.log.levels.INFO)
end

local function ensure_path()
  vim.fn.mkdir(local_bin, "p")
  local path = vim.env.PATH or ""
  if not path:find(local_bin, 1, true) then
    vim.env.PATH = local_bin .. path_sep .. path
  end
end

local function run(cmd, cb, opts)
  log("$ " .. table.concat(cmd, " "))
  local system_opts = vim.tbl_extend("force", { text = true }, opts or {})
  local ok, proc = pcall(vim.system, cmd, system_opts, function(res)
    vim.schedule(function()
      log(("exit=%s\n%s%s"):format(tostring(res.code), res.stdout or "", res.stderr or ""))
      cb(res.code == 0, res)
    end)
  end)
  if not ok then
    log("spawn failed: " .. tostring(proc))
    vim.schedule(function()
      cb(false, { code = -1, stderr = tostring(proc) })
    end)
  end
end

local function download(url, dest, cb)
  if vim.fn.executable("curl") ~= 1 then
    log("curl 不可用，无法下载：" .. url)
    return cb(false)
  end
  vim.fn.mkdir(vim.fn.fnamemodify(dest, ":h"), "p")
  run({ "curl", "-fL", "--retry", "2", "--connect-timeout", "20", "-o", dest, url }, cb)
end

local function fail_path(name)
  return state_dir .. "/fail-" .. name
end

local function failed_recently(name)
  local stat = uv.fs_stat(fail_path(name))
  return stat ~= nil and (os.time() - stat.mtime.sec) < 6 * 3600
end

local function mark_failed(name)
  local f = io.open(fail_path(name), "w")
  if f then
    f:write(tostring(os.time()))
    f:close()
  end
end

local function clear_failed(name)
  pcall(uv.fs_unlink, fail_path(name))
end

local lock_path = state_dir .. "/lock"

local function pid_alive(pid)
  if not pid then
    return false
  end
  local ok, res = pcall(uv.kill, pid, 0)
  return ok and res == 0
end

local function acquire_lock()
  local stat = uv.fs_stat(lock_path)
  if stat then
    local f = io.open(lock_path, "r")
    local pid = f and tonumber(f:read("*a"))
    if f then
      f:close()
    end
    -- 进程仍存活且锁未过期时，认为另一个 Neovim 正在引导
    if pid_alive(pid) and (os.time() - stat.mtime.sec) < 1800 then
      return false
    end
    pcall(uv.fs_unlink, lock_path)
  end
  local f = io.open(lock_path, "w")
  if f then
    f:write(tostring(vim.fn.getpid()))
    f:close()
  end
  return true
end

local function release_lock()
  pcall(uv.fs_unlink, lock_path)
end

local function arch()
  local machine = (uv.os_uname().machine or ""):lower()
  if machine:find("arm") or machine:find("aarch") then
    return "aarch64"
  end
  return "x86_64"
end

local function brew_install(formula, cask, cb)
  if vim.fn.executable("brew") ~= 1 then
    return cb(false)
  end
  local cmd = { "brew", "install" }
  if cask then
    table.insert(cmd, "--cask")
  end
  table.insert(cmd, formula)
  run(cmd, function(ok)
    cb(ok)
  end, {
    env = {
      HOMEBREW_NO_AUTO_UPDATE = "1",
      HOMEBREW_NO_INSTALL_CLEANUP = "1",
      HOMEBREW_NO_ENV_HINTS = "1",
    },
  })
end

local function winget_install(id, cb)
  if vim.fn.executable("winget") ~= 1 then
    return cb(false)
  end
  run({
    "winget",
    "install",
    "--id",
    id,
    "-e",
    "--silent",
    "--accept-source-agreements",
    "--accept-package-agreements",
  }, function(ok)
    cb(ok)
  end)
end

local function linux_install(pkg, cb)
  local sudo = {}
  if vim.fn.executable("sudo") == 1 then
    vim.fn.system({ "sudo", "-n", "true" })
    if vim.v.shell_error == 0 then
      sudo = { "sudo", "-n" }
    end
  end

  local cmd
  if vim.fn.executable("apt-get") == 1 then
    cmd = vim.list_extend(vim.deepcopy(sudo), { "apt-get", "install", "-y", pkg })
  elseif vim.fn.executable("dnf") == 1 then
    cmd = vim.list_extend(vim.deepcopy(sudo), { "dnf", "install", "-y", pkg })
  elseif vim.fn.executable("pacman") == 1 then
    cmd = vim.list_extend(vim.deepcopy(sudo), { "pacman", "-S", "--noconfirm", pkg })
  elseif vim.fn.executable("zypper") == 1 then
    cmd = vim.list_extend(vim.deepcopy(sudo), { "zypper", "--non-interactive", "install", pkg })
  else
    return cb(false)
  end
  run(cmd, function(ok)
    cb(ok)
  end)
end

local function install_file(src, name, cb)
  vim.fn.mkdir(local_bin, "p")
  local dest = local_bin .. "/" .. name
  pcall(uv.fs_unlink, dest)
  local ok = uv.fs_copyfile(src, dest)
  if ok and not is_win then
    vim.fn.system({ "chmod", "+x", dest })
  end
  cb(ok ~= nil and vim.fn.executable(dest) == 1)
end

--------------------------------------------------------------------------
-- ripgrep
--------------------------------------------------------------------------
local function download_ripgrep(cb)
  local url
  if is_mac then
    url = ("https://github.com/BurntSushi/ripgrep/releases/download/14.1.1/ripgrep-14.1.1-%s-apple-darwin.tar.gz"):format(
      arch()
    )
  elseif is_linux then
    local suffix = arch() == "aarch64" and "aarch64-unknown-linux-gnu" or "x86_64-unknown-linux-musl"
    url = "https://github.com/BurntSushi/ripgrep/releases/download/14.1.1/ripgrep-14.1.1-" .. suffix .. ".tar.gz"
  else
    url = "https://github.com/BurntSushi/ripgrep/releases/download/14.1.1/ripgrep-14.1.1-x86_64-pc-windows-msvc.zip"
  end

  local tmp = vim.fn.tempname()
  vim.fn.mkdir(tmp, "p")
  local archive = tmp .. (is_win and "/rg.zip" or "/rg.tar.gz")

  download(url, archive, function(ok)
    if not ok then
      return cb(false)
    end
    local cmd = is_win and { "tar", "-xf", archive, "-C", tmp } or { "tar", "-xzf", archive, "-C", tmp }
    run(cmd, function(ok2)
      if not ok2 then
        return cb(false)
      end
      local candidates = {
        tmp .. "/rg",
        tmp .. "/rg.exe",
        vim.fn.glob(tmp .. "/*/rg", false, true)[1],
        vim.fn.glob(tmp .. "/*/rg.exe", false, true)[1],
      }
      local found
      for _, path in ipairs(candidates) do
        if path and path ~= "" and vim.fn.filereadable(path) == 1 then
          found = path
          break
        end
      end
      if not found then
        return cb(false)
      end
      install_file(found, is_win and "rg.exe" or "rg", cb)
    end)
  end)
end

local function install_ripgrep(cb)
  if vim.fn.executable("rg") == 1 then
    return cb(true)
  end

  if is_mac and vim.fn.executable("brew") == 1 then
    return brew_install("ripgrep", false, function(ok)
      if ok then
        return cb(true)
      end
      download_ripgrep(cb)
    end)
  elseif is_win then
    return winget_install("BurntSushi.ripgrep.MSVC", function(ok)
      if ok then
        return cb(true)
      end
      download_ripgrep(cb)
    end)
  end

  linux_install("ripgrep", function(ok)
    if ok then
      return cb(true)
    end
    download_ripgrep(cb)
  end)
end

--------------------------------------------------------------------------
-- lazygit
--------------------------------------------------------------------------
local function install_lazygit(cb)
  if vim.fn.executable("lazygit") == 1 then
    return cb(true)
  end
  if is_mac and vim.fn.executable("brew") == 1 then
    return brew_install("lazygit", false, cb)
  elseif is_win then
    return winget_install("JesseDuffield.lazygit", cb)
  end
  linux_install("lazygit", cb)
end

--------------------------------------------------------------------------
-- tree-sitter CLI
--------------------------------------------------------------------------
local function mason_install(name, cb)
  local ok, registry = pcall(require, "mason-registry")
  if not ok then
    return cb(false)
  end
  registry.refresh(function(success)
    vim.schedule(function()
      if not success then
        return cb(false)
      end
      local okp, pkg = pcall(registry.get_package, name)
      if not okp then
        return cb(false)
      end
      if pkg:is_installed() then
        return cb(true)
      end
      pkg:install({}, function(success2)
        vim.schedule(function()
          cb(success2)
        end)
      end)
    end)
  end)
end

local function install_tree_sitter(cb)
  if vim.fn.executable("tree-sitter") == 1 then
    return cb(true)
  end
  if is_mac and vim.fn.executable("brew") == 1 then
    return brew_install("tree-sitter-cli", false, function(ok)
      if ok then
        return cb(true)
      end
      mason_install("tree-sitter-cli", cb)
    end)
  end
  mason_install("tree-sitter-cli", cb)
end

--------------------------------------------------------------------------
-- Nerd Font
--------------------------------------------------------------------------
local function font_installed()
  if is_mac then
    return #vim.fn.glob((vim.env.HOME or "") .. "/Library/Fonts/HackNerdFont*", false, true) > 0
      or #vim.fn.glob("/Library/Fonts/HackNerdFont*", false, true) > 0
  elseif is_linux then
    if #vim.fn.glob((vim.env.HOME or "") .. "/.local/share/fonts/HackNerdFont*", false, true) > 0 then
      return true
    end
    local out = vim.fn.system("fc-list 2>/dev/null | grep -i 'Hack Nerd'")
    return out ~= nil and out ~= ""
  elseif is_win then
    return #vim.fn.glob(
      (vim.env.LOCALAPPDATA or "") .. "/Microsoft/Windows/Fonts/HackNerdFont*",
      false,
      true
    ) > 0
  end
  return true
end

local function download_nerd_font(dest_dir, cb)
  local tmp = vim.fn.tempname()
  vim.fn.mkdir(tmp, "p")
  local zip = tmp .. "/Hack.zip"
  download("https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Hack.zip", zip, function(ok)
    if not ok then
      return cb(false)
    end
    vim.fn.mkdir(dest_dir, "p")
    run({ "unzip", "-o", zip, "-d", dest_dir }, function(ok2)
      if not ok2 then
        return cb(false)
      end
      if is_linux and vim.fn.executable("fc-cache") == 1 then
        run({ "fc-cache", "-f" }, function()
          cb(true)
        end)
      else
        cb(true)
      end
    end)
  end)
end

local function install_font(cb)
  if font_installed() then
    return cb(true)
  end

  if is_mac then
    local font_dir = (vim.env.HOME or "") .. "/Library/Fonts"
    if vim.fn.executable("brew") == 1 then
      return brew_install("font-hack-nerd-font", true, function(ok)
        if ok then
          return cb(true)
        end
        download_nerd_font(font_dir, cb)
      end)
    end
    return download_nerd_font(font_dir, cb)
  elseif is_win then
    -- 尽力而为：部分 winget 源提供 Nerd Font 包
    return winget_install("DEVCOM.HackNerdFont", cb)
  end

  return download_nerd_font((vim.env.HOME or "") .. "/.local/share/fonts/HackNerdFont", cb)
end

--------------------------------------------------------------------------
-- 中文输入法工具
--------------------------------------------------------------------------
local function install_macism(cb)
  if not is_mac then
    return cb(true)
  end
  if vim.fn.executable("macism") == 1 then
    return cb(true)
  end
  local asset = arch() == "aarch64" and "macism-arm64" or "macism-x86_64"
  local dest = local_bin .. "/macism"
  download("https://github.com/laishulu/macism/releases/latest/download/" .. asset, dest, function(ok)
    if not ok then
      return cb(false)
    end
    vim.fn.system({ "chmod", "+x", dest })
    cb(vim.fn.executable(dest) == 1)
  end)
end

local function install_im_select(cb)
  if not is_win then
    return cb(true)
  end
  if vim.fn.executable("im-select.exe") == 1 then
    return cb(true)
  end
  local dest = local_bin .. "/im-select.exe"
  download(
    "https://github.com/daipeihust/im-select/raw/1.0.1/im-select-win/out/x64/im-select.exe",
    dest,
    function(ok)
      cb(ok and vim.fn.executable(dest) == 1)
    end
  )
end

--------------------------------------------------------------------------
-- 任务编排
--------------------------------------------------------------------------
local function build_tasks(force)
  local tasks = {}

  local function add(name, check, fn, ok_msg)
    if check() then
      return
    end
    if not force and failed_recently(name) then
      return
    end
    tasks[#tasks + 1] = { name = name, fn = fn, ok_msg = ok_msg }
  end

  add("tree-sitter", function()
    return vim.fn.executable("tree-sitter") == 1
  end, install_tree_sitter, "tree-sitter CLI 已安装")

  add("ripgrep", function()
    return vim.fn.executable("rg") == 1
  end, install_ripgrep, "ripgrep 已安装")

  add("lazygit", function()
    return vim.fn.executable("lazygit") == 1
  end, install_lazygit, "lazygit 已安装")

  add("font", font_installed, install_font, "Hack Nerd Font 已安装；请重启终端并选择 Hack Nerd Font")

  if is_mac then
    add("macism", function()
      return vim.fn.executable("macism") == 1
    end, install_macism, "macism 已安装；重启 Neovim 后输入法切换生效")
  elseif is_win then
    add("im-select", function()
      return vim.fn.executable("im-select.exe") == 1
    end, install_im_select, "im-select 已安装；重启 Neovim 后输入法切换生效")
  end

  return tasks
end

local function check_environment()
  if vim.fn.has("nvim-0.12") == 0 then
    notify("Neovim 版本低于 0.12，新版 Treesitter 可能无法工作", vim.log.levels.WARN)
  end
  local has_cc = vim.fn.executable("cc") == 1
    or vim.fn.executable("gcc") == 1
    or vim.fn.executable("clang") == 1
    or vim.fn.executable("cl") == 1
  if not has_cc then
    notify(
      "未找到 C 编译器，Treesitter 无法编译解析器。macOS 执行 xcode-select --install；Linux 安装 build-essential；Windows 安装 MSVC Build Tools",
      vim.log.levels.WARN
    )
  end
end

function M.run(force)
  if #vim.api.nvim_list_uis() == 0 then
    return
  end
  ensure_path()
  local tasks = build_tasks(force)
  if #tasks == 0 then
    if force then
      notify("系统依赖已齐全")
    end
    return
  end
  if not acquire_lock() then
    log("另一个 Neovim 实例正在执行引导，跳过")
    return
  end

  notify(("缺少 %d 项系统依赖，开始后台安装（日志：%s）"):format(#tasks, log_path))
  local index = 0

  local function step()
    index = index + 1
    local task = tasks[index]
    if not task then
      release_lock()
      notify("系统依赖检查完成")
      return
    end

    notify("正在安装：" .. task.name)
    local done = false
    local function finish(ok)
      if done then
        return
      end
      done = true

      if ok then
        clear_failed(task.name)
        notify(task.ok_msg or (task.name .. " 已安装"))
        if task.name == "tree-sitter" then
          vim.schedule(function()
            vim.api.nvim_exec_autocmds("User", { pattern = "NvimBootstrapTreeSitterReady" })
          end)
        elseif task.name == "macism" or task.name == "im-select" then
          -- 输入法模块启动时未检测到工具，安装后重新加载
          package.loaded["config.ime"] = nil
          pcall(require, "config.ime")
        end
      else
        mark_failed(task.name)
        notify(
          ("自动安装 %s 失败，请手动安装。详情：%s"):format(task.name, log_path),
          vim.log.levels.WARN
        )
      end
      step()
    end

    local ok, err = pcall(task.fn, finish)
    if not ok then
      log("task error: " .. tostring(err))
      finish(false)
    end
  end

  step()
end

function M.setup()
  if vim.g.bootstrap == false then
    return
  end
  if #vim.api.nvim_list_uis() == 0 then
    return
  end

  check_environment()

  vim.api.nvim_create_user_command("NvimBootstrap", function()
    for _, name in ipairs({ "tree-sitter", "ripgrep", "lazygit", "font", "macism", "im-select" }) do
      clear_failed(name)
    end
    M.run(true)
  end, { desc = "检查并自动安装缺失的系统依赖" })

  local function start()
    vim.defer_fn(function()
      M.run(false)
    end, 1000)
  end

  if vim.v.vim_did_enter == 1 then
    start()
  else
    vim.api.nvim_create_autocmd("VimEnter", {
      once = true,
      callback = start,
      desc = "启动后检查系统依赖",
    })
  end
end

-- 暴露给测试
M._build_tasks = build_tasks
M._font_installed = font_installed
M._run = run

return M
