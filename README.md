# Neovim 配置

一套跨平台（macOS / Linux / Windows）、贴近原生 Vim 的 Neovim 配置。
打开任意语言文件会自动加载对应 LSP，并自带 Treesitter 高亮、模糊查找、
搜索替换、文件树、终端标签、自动补全和中文输入法切换。

> 图文版说明：用浏览器打开 `~/.config/nvim/README.html`。

## 一键安装（macOS / Linux）

使用 curl：

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/Mark24Code/nvim-config/main/install.sh)"
```

使用 wget：

```bash
bash -c "$(wget -qO- https://raw.githubusercontent.com/Mark24Code/nvim-config/main/install.sh)"
```

脚本会安装 git 和 Neovim 0.12+，把配置克隆到 `~/.config/nvim`（已有配置自动备份），并预装插件。LSP、Treesitter 解析器、ripgrep、字体和输入法工具会在首次打开 Neovim 时自动完成。

也可以手动克隆：

```bash
git clone https://github.com/Mark24Code/nvim-config.git ~/.config/nvim
```

## 环境要求

唯一需要手动安装的是 Neovim **0.12+**。首次启动会自动安装其余依赖：

- 插件（lazy.nvim 自举）
- 语言服务器（Mason）
- tree-sitter CLI 与 33 个解析器
- ripgrep（全局搜索）
- lazygit（Git 浮窗界面）
- Hack Nerd Font
- 中文输入法切换工具（macOS macism / Windows im-select）

还需要 git（下载插件和 LSP）与 C 编译器（Treesitter 编译解析器）；macOS 的 Xcode Command Line Tools 通常同时提供两者。

```bash
# macOS
brew install neovim
```

```bash
# Debian / Ubuntu（版本低于 0.12 时请用官方 AppImage）
sudo apt install neovim
```

```powershell
# Windows（配置目录 %LOCALAPPDATA%\nvim）
winget install Neovim.Neovim
```

## 首次启动

把配置目录放到 `~/.config/nvim`（Windows 为 `%LOCALAPPDATA%\nvim`），然后运行：

```bash
nvim
```

- 自动安装插件、LSP、tree-sitter、ripgrep、字体和输入法工具。
- 不指定文件启动（`nvim` 或 `nvim .`）时自动打开文件树，`空格 e` 可以收起。
- 字体安装后请在终端里选择 `Hack Nerd Font`；输入法工具安装后重启一次 Neovim。
- 安装失败可执行 `:NvimBootstrap` 重试，日志在 `stdpath("log")/bootstrap.log`。
- 关闭自动引导：在 `init.lua` 中设置 `vim.g.bootstrap = false`。
- Java 的 jdtls 需要 Java 25 并单独安装；Ruby 项目需要先执行 `bundle install`。

## 终端和编辑器之间切换焦点

默认终端在下方打开：

- **编辑器 → 终端**：`<C-\>` 打开终端（光标直接在终端里）；终端已经打开时按 `Ctrl+j` 跳到下方终端窗口。
- **终端 → 编辑器**：在终端输入状态按 `Ctrl+k` 直接跳回上方编辑器；或按 `Esc Esc` 回到普通模式后再按 `Ctrl+k`。
- **任意方向**：`Ctrl+h/j/k/l` 在窗口之间移动，与编辑器分屏一致。
- **隐藏终端回编辑器**：`Esc Esc` 后按 `<C-\>`。
- **打开 Lazygit**：`空格 g g` 在浮窗中打开，按 `q` 退出。

## 键位约定

- `<leader>` 是 **空格**。
- 单独按一次 **空格** 会打开常用菜单（VSCode 左侧栏风格）：
  目录树、搜索替换、Git 与分支、插件管理、终端、重载配置。
- 原生 Vim 键位全部保留：`:w`、`<C-w>` 窗口操作、`gd`、`%` 等。
- 三种平台使用完全相同的键位。
- 菜单只放常用入口，其余功能统一用 `:` 命令；`:Commands` 搜索全部命令。
- `空格 ?` 打开键盘示意图（按键按分组着色）；`:KeymapHelp` 打开可中文搜索的完整键位列表。
- 按 `g`、`z`、`'`、`"` 等原生前缀键时，which-key 弹窗仍用中文说明。

常用快捷键：

| 按键 | 功能 |
| --- | --- |
| `空格` | 打开常用菜单 |
| `空格 e` | 显示 / 隐藏目录树 |
| `空格 f` | 搜索替换子菜单 |
| `空格 g` | Git 与分支子菜单 |
| `空格 l` | 插件管理（Lazy） |
| `空格 t` | 显示 / 隐藏终端 |
| `空格 r` | 重载配置（保留已打开的文件） |
| `空格 w` / `W` | 保存文件 / 保存所有文件 |
| `空格 q` / `Q` | 退出窗口 / 退出全部 |
| `空格 ?` | 快捷键键盘示意图 |
| `<C-p>` | 快速打开文件（输入 `:` 行号跳转、`@` 搜索函数） |
| `空格 f f` / `f g` | 查找文件 / 全局搜索 |
| `空格 f r` / `f W` | 项目内搜索替换 / 替换光标下的单词 |
| `空格 g g` | 打开 Lazygit（浮窗） |
| `<C-\>` | 显示或隐藏终端；`2<C-\>` 打开第 2 个终端 |
| `<C-h/j/k/l>` | 在窗口之间移动 |
| `[d` / `]d` | 上一条 / 下一条诊断 |

其余功能（分屏、缓冲区、主题、代码操作等）使用命令：

| 命令 | 功能 |
| --- | --- |
| `:Commands` | 命令面板（搜索全部命令） |
| `:KeymapHelp` | 可中文搜索的完整快捷键列表 |
| `:Find` / `:Grep` / `:GrepWord` | 查找文件 / 全局搜索 / 搜索光标单词 |
| `:Buffers` / `:Recent` / `:HelpTags` | 缓冲区 / 最近文件 / Vim 帮助 |
| `:Symbols` / `:WorkspaceSymbols` | 当前文件符号 / 项目符号 |
| `:Diagnostics` / `:DiagLine` | 诊断列表 / 当前行诊断 |
| `:Term` / `:Term 2` / `:TermFloat` / `:TermRight` | 终端 / 第 2 个终端 / 浮动 / 右侧 |
| `:Lazygit` / `:GitGraph` / `:GitGraphCurrent` | Lazygit / 全部分支图 / 当前分支图 |
| `:Format` / `:Rename` / `:CodeAction` | 格式化 / 重命名 / 代码操作 |
| `:BufOnly` / `:Spell` | 关闭其他缓冲区 / 切换拼写检查 |
| `:Theme` / `:ImeToggle` / `:ConfigReload` | 切换主题 / 切换输入法 / 重载配置 |
| `:Mason` / `:checkhealth` | 语言服务器管理 / 健康检查 |

## 搜索与替换

快速打开（`Ctrl+p` 或 `空格 f f`）是 VSCode 风格：

- 直接输入：按文件名查找
- 输入 `:42`：回车跳到第 42 行
- 输入 `@名字`：搜索当前文件的函数、类、变量等符号（优先 LSP，没有 LSP 时用 treesitter）

全局搜索内容用 `空格 f g`。项目级替换用 `空格 f r`：填好搜索和替换内容后会实时预览 diff，按 `空格 r` 写入文件，`空格 c` 关闭窗口。`空格 f W` 会把光标下的单词直接填入搜索框。

## 主题

执行 `:Theme` 打开主题选择器，支持中文模糊搜索（例如“浅色”“森林”“猫”）。只有在候选项上按上下键（或 `Ctrl+n/p`）移动时才实时预览整个界面；输入搜索词或按空格不会改变界面。回车确认并保存，Esc 取消并恢复原主题。

| 主题 | 模式 |
| --- | --- |
| Tokyo Night | 深色 |
| Catppuccin Mocha | 深色 |
| Catppuccin Latte | 浅色 |
| Gruvbox | 深色 |
| Everforest | 深色 |
| Nordfox | 深色 |
| Rosé Pine Dawn | 浅色 |
| Kanagawa（默认） | 深色 |

直接切换：`:Theme gruvbox`、`:Theme catppuccin-latte`。

主题会同时更新 Neovim 界面和内置 `:terminal` 的 16 色 ANSI 调色板（参考 Omarchy 的 `colors.toml`）。已经打开的终端需要重新打开才会应用新配色；宿主终端（iTerm、Ghostty 等）自己的主题不受影响。选择保存在 `stdpath("state")/theme`。

## LSP 中文

- `lua_ls`：诊断和悬停文档使用简体中文（`--locale=zh-cn`）
- `ts_ls`：TypeScript / JavaScript / TSX / JSX 诊断使用简体中文（`init_options.locale = "zh-CN"`）
- 其他服务器（pyright、gopls、rust_analyzer、clangd 等）目前只有英文诊断

`.tsx` / `.jsx` 会自动识别为 `typescriptreact` / `javascriptreact`，由 ts_ls 提供 JSX 补全和诊断，treesitter 与 emmet 负责高亮和标签补全。独立 TSX 文件若没有 React 类型，会提示缺少 `@types/react`；在 React 项目里安装依赖后即可消失。

## 中文输入法

- 离开插入模式（`Esc` 或 `Esc Esc`）立即切回英文输入法。
- 进入插入模式时，恢复**上次离开插入模式时**的输入法：上次是中文就恢复中文，上次是英文就保持英文。
- 普通模式按 `Esc` 也会确保切回英文。
- 命令行模式（`:`）只切英文，不会覆盖插入模式的记忆；中文插入后执行命令，再按 `i` 仍会恢复中文。
- 终端里按 `Esc Esc` 回到普通模式时切英文；终端输入过程中不自动切换，保持 shell 自己的习惯。

**第一次怎么输入中文：**

- 在插入模式下用系统输入法快捷键切到中文（macOS 默认 `Ctrl+Space`，或鼠须管自己的切换键），配置会记住这个选择。
- 也可以随时执行 `:ImeToggle` 手动切换中文 / 英文。
- 如果启动 Neovim 时系统输入法已经是中文，进入插入模式会自动恢复中文。

各平台工具：- macOS：`macism`（已安装）
- Windows：`im-select.exe`（需放入 PATH）
- Linux：`fcitx5-remote` 或 `ibus`（自动识别）

没有安装切换工具时该功能自动跳过，不影响编辑器其他部分。

## 目录结构

```text
~/.config/nvim/
├── init.lua                # 入口、leader、lazy 引导
├── lua/config/
│   ├── options.lua         # 行号、缩进、剪贴板等
│   ├── autocmds.lua        # 窗口缩放自适应、按语言缩进、启动打开文件树
│   ├── keymaps.lua         # 原生键位与保存 / 退出
│   ├── quick_open.lua      # VSCode 风格快速打开（: 行号、@ 符号）
│   ├── menu.lua            # 空格菜单、彩色分组、键盘示意图
│   ├── commands.lua        # 菜单之外的全部 : 命令
│   ├── keymap_help.lua     # :KeymapHelp 中文快捷键列表
│   ├── native_keys.lua     # 原生 Vim 键位中文说明
│   ├── which_key_zh.lua    # which-key 书签 / 寄存器菜单中文
│   ├── reload.lua          # 重新加载配置（保留会话）
│   └── ime.lua             # 中文输入法自动切换
└── lua/plugins/
    ├── colorscheme.lua     # 8 套主题（默认 Kanagawa）
    ├── ui.lua              # 状态栏、标签栏、which-key
    ├── editor.lua          # Git 标记、注释、括号
    ├── treesitter.lua      # 语法高亮
    ├── lsp.lua             # 语言服务器与 Mason
    ├── completion.lua      # nvim-cmp 自动补全
    ├── telescope.lua       # 模糊查找
    ├── replace.lua         # 搜索替换（grug-far）
    ├── filetree.lua        # neo-tree 文件树
    └── terminal.lua        # toggleterm 终端
```

## 增删语言

```vim
:LspInstall zls      " 安装 Zig 语言服务器
:TSInstall zig       " 安装 Zig 语法解析器
```

再把服务器名加入 `lua/plugins/lsp.lua` 的 `ensure_installed`，
解析器名加入 `lua/plugins/treesitter.lua` 的 `install` 列表，
换机器时会自动装好。

## 排查

- `:checkhealth`：整体健康检查
- `:checkhealth lsp`：LSP 状态
- `:Mason`：查看语言服务器安装情况
- `:Lazy`：查看插件状态
- 图标显示为方块：在终端里把字体换成 `Hack Nerd Font`
- 全局搜索报错：安装 `ripgrep`

## 说明

本配置不会修改系统 Neovim 的默认行为文件；删除或重命名
`~/.config/nvim` 即可恢复默认。
