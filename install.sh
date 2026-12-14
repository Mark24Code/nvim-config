#!/usr/bin/env bash
# ============================================================
# Neovim 配置一键安装脚本（macOS / Linux）
#
# 用法：
#   bash install.sh              # 安装并克隆配置
#   bash install.sh --run        # 安装完成后直接启动 nvim
#   bash install.sh --skip-plugins
#
# 一行安装：
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/Mark24Code/nvim-config/main/install.sh)"
#   bash -c "$(wget -qO- https://raw.githubusercontent.com/Mark24Code/nvim-config/main/install.sh)"
#
# 脚本只做四件事：
#   1. 确保 git 可用
#   2. 安装 Neovim 0.12+（已有的足够新则跳过；Linux 优先用 apt/dnf/pacman 等系统包管理器，版本过旧再回退官方预编译包）
#   3. 克隆配置到 ~/.config/nvim（已有配置自动备份）
#   4. 预装插件；LSP、Treesitter 解析器和系统工具在首次打开时自动完成
# ============================================================
set -euo pipefail

REPO_URL="${NVIM_CONFIG_REPO:-https://github.com/Mark24Code/nvim-config.git}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
MIN_MINOR=12 # Neovim 0.12+

LAUNCH=0
SKIP_PLUGINS=0

usage() {
  cat <<'EOF'
用法：bash install.sh [选项]

  --run            安装完成后直接启动 nvim
  --skip-plugins   跳过插件预装
  -h, --help       显示帮助

环境变量：
  NVIM_CONFIG_REPO   配置仓库地址（默认 https://github.com/Mark24Code/nvim-config.git）
  XDG_CONFIG_HOME    配置根目录（默认 ~/.config）
EOF
}

for arg in "$@"; do
  case "$arg" in
    --run) LAUNCH=1 ;;
    --skip-plugins) SKIP_PLUGINS=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "未知参数：$arg" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [ -t 1 ]; then
  C_BLUE=$'\033[1;34m'
  C_GREEN=$'\033[1;32m'
  C_YELLOW=$'\033[1;33m'
  C_RED=$'\033[1;31m'
  C_RESET=$'\033[0m'
else
  C_BLUE="" C_GREEN="" C_YELLOW="" C_RED="" C_RESET=""
fi

info() { printf '%s==>%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok() { printf '%s✓%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%swarning:%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die() {
  printf '%serror:%s %s\n' "$C_RED" "$C_RESET" "$*" >&2
  exit 1
}

need() { command -v "$1" >/dev/null 2>&1; }

OS="$(uname -s)"
ARCH="$(uname -m)"

download() {
  local url="$1" dest="$2"
  if need curl; then
    curl -fL --retry 3 --connect-timeout 20 -o "$dest" "$url"
  elif need wget; then
    wget -O "$dest" "$url"
  else
    die "需要 curl 或 wget 才能下载"
  fi
}

as_root() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif need sudo; then
    sudo "$@"
  else
    return 1
  fi
}

pm_install() {
  local pkg="$1"
  if need brew; then
    HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 brew install "$pkg"
  elif need apt-get; then
    as_root apt-get update && as_root apt-get install -y "$pkg"
  elif need dnf; then
    as_root dnf install -y "$pkg"
  elif need pacman; then
    as_root pacman -S --noconfirm "$pkg"
  elif need zypper; then
    as_root zypper --non-interactive install "$pkg"
  else
    return 1
  fi
}

install_git() {
  need git && return 0
  info "未找到 git，正在安装…"
  if [ "$OS" = "Darwin" ]; then
    if need brew; then
      pm_install git || die "git 安装失败，请手动安装后重试"
    else
      warn "请先执行 xcode-select --install 安装 Xcode Command Line Tools（其中包含 git）"
      die "git 不可用"
    fi
  else
    pm_install git || die "git 安装失败，请使用系统包管理器手动安装后重试"
  fi
}

nvim_version_ok() {
  local bin="$1"
  [ -n "$bin" ] || return 1
  if [ ! -x "$bin" ] && ! command -v "$bin" >/dev/null 2>&1; then
    return 1
  fi
  local v major minor
  v="$("$bin" --version 2>/dev/null | head -n 1 | awk '{print $2}')"
  v="${v#v}"
  [ -n "$v" ] || return 1
  major="${v%%.*}"
  minor="${v#*.}"
  minor="${minor%%.*}"
  case "$major" in '' | *[!0-9]*) return 1 ;; esac
  case "$minor" in '' | *[!0-9]*) return 1 ;; esac
  [ "$major" -gt 0 ] || [ "$minor" -ge "$MIN_MINOR" ]
}

add_local_bin_to_rcs() {
  local marker="# >>> nvim-config: ~/.local/bin >>>"
  local line='export PATH="$HOME/.local/bin:$PATH"'
  local wrote=0

  for rc in "$HOME/.profile" "$HOME/.bashrc" "$HOME/.zshrc"; do
    [ -f "$rc" ] || continue
    grep -qF "$marker" "$rc" && continue
    printf '\n%s\n%s\n%s\n' "$marker" "$line" "# <<< nvim-config: ~/.local/bin <<<" >>"$rc"
    wrote=1
  done

  if [ "$wrote" -eq 0 ] && [ ! -f "$HOME/.profile" ]; then
    printf '%s\n%s\n%s\n' "$marker" "$line" "# <<< nvim-config: ~/.local/bin <<<" >>"$HOME/.profile"
    wrote=1
  fi

  if [ "$wrote" -eq 1 ]; then
    info "已将 ~/.local/bin 写入 shell 配置；重新打开终端或 source 配置后生效"
  fi
}

install_nvim_prebuilt() {
  local asset top
  case "$OS" in
    Darwin)
      case "$ARCH" in
        arm64 | aarch64)
          asset="nvim-macos-arm64.tar.gz"
          top="nvim-macos-arm64"
          ;;
        x86_64)
          asset="nvim-macos-x86_64.tar.gz"
          top="nvim-macos-x86_64"
          ;;
        *) die "不支持的 macOS 架构：$ARCH" ;;
      esac
      ;;
    Linux)
      case "$ARCH" in
        x86_64 | amd64)
          asset="nvim-linux-x86_64.tar.gz"
          top="nvim-linux-x86_64"
          ;;
        aarch64 | arm64)
          asset="nvim-linux-arm64.tar.gz"
          top="nvim-linux-arm64"
          ;;
        *) die "不支持的 Linux 架构：$ARCH" ;;
      esac
      ;;
    *) die "不支持的系统：$OS" ;;
  esac

  local url="https://github.com/neovim/neovim/releases/latest/download/$asset"
  local tmp
  tmp="$(mktemp -d)"
  info "下载 Neovim（${asset}）…"
  download "$url" "$tmp/$asset" || die "Neovim 下载失败"
  tar -xzf "$tmp/$asset" -C "$tmp" || die "Neovim 解压失败"
  [ -d "$tmp/$top" ] || die "Neovim 压缩包结构异常"

  local dest="$HOME/.local/opt/nvim"
  rm -rf "$dest"
  mkdir -p "$(dirname "$dest")"
  mv "$tmp/$top" "$dest"
  mkdir -p "$HOME/.local/bin"
  ln -sfn "$dest/bin/nvim" "$HOME/.local/bin/nvim"

  if [ "$OS" = "Darwin" ] && need xattr; then
    xattr -dr com.apple.quarantine "$dest" 2>/dev/null || true
  fi

  rm -rf "$tmp"
  export PATH="$HOME/.local/bin:$PATH"
  add_local_bin_to_rcs
  NVIM_BIN="$HOME/.local/bin/nvim"
}

detect_linux_pm() {
  local id="" id_like=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    id="${ID:-}"
    id_like="${ID_LIKE:-}"
    case "$id $id_like" in
      *ubuntu* | *debian* | *linuxmint* | *pop*) echo apt; return 0 ;;
      *fedora* | *rhel* | *centos* | *rocky* | *almalinux*) echo dnf; return 0 ;;
      *arch* | *manjaro* | *endeavouros* | *garuda*) echo pacman; return 0 ;;
    esac
  fi
  # 无法从 os-release 判断时，按可用命令回退
  if need apt-get; then echo apt
  elif need dnf; then echo dnf
  elif need pacman; then echo pacman
  elif need zypper; then echo zypper
  else echo ""
  fi
}

linux_pm_install_nvim() {
  local pm
  pm="$(detect_linux_pm)"
  case "$pm" in
    apt)
      info "使用 apt（Ubuntu/Debian）安装 Neovim…"
      as_root apt-get update && as_root apt-get install -y neovim
      ;;
    dnf)
      info "使用 dnf（Fedora/RHEL）安装 Neovim…"
      as_root dnf install -y neovim
      ;;
    pacman)
      info "使用 pacman（Arch Linux）安装 Neovim…"
      as_root pacman -S --needed --noconfirm neovim
      ;;
    zypper)
      info "使用 zypper 安装 Neovim…"
      as_root zypper --non-interactive install neovim
      ;;
    *)
      return 1
      ;;
  esac
}

install_nvim() {
  local current
  current="$(command -v nvim 2>/dev/null || true)"
  if nvim_version_ok "$current"; then
    NVIM_BIN="$current"
    ok "Neovim 已满足要求：$("$NVIM_BIN" --version | head -n 1)"
    return
  fi

  if [ "$OS" = "Linux" ]; then
    if linux_pm_install_nvim; then
      hash -r 2>/dev/null || true
      current="$(command -v nvim 2>/dev/null || true)"
      if nvim_version_ok "$current"; then
        NVIM_BIN="$current"
        ok "Neovim 已就绪：$("$NVIM_BIN" --version | head -n 1)"
        return
      fi
      if [ -n "$current" ]; then
        warn "系统包管理器提供的 Neovim 版本过旧（$("$current" --version | head -n 1)），改用官方预编译包"
        warn "若终端仍调用旧版本，请执行 hash -r 或重新打开终端"
      else
        warn "系统包管理器安装未生效，改用官方预编译包"
      fi
    else
      warn "未找到可用的系统包管理器，改用官方预编译包"
    fi
  fi

  if [ "$OS" = "Darwin" ] && need brew; then
    info "通过 Homebrew 安装 / 升级 Neovim…"
    HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 brew upgrade neovim ||
      HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 brew install neovim ||
      true
    current="$(command -v nvim 2>/dev/null || true)"
    if nvim_version_ok "$current"; then
      NVIM_BIN="$current"
      ok "Neovim 已就绪：$("$NVIM_BIN" --version | head -n 1)"
      return
    fi
    warn "Homebrew 版本过旧或安装失败，改用官方预编译包"
  fi

  install_nvim_prebuilt
  nvim_version_ok "$NVIM_BIN" || die "Neovim 安装后仍无法运行"
  ok "Neovim 已就绪：$("$NVIM_BIN" --version | head -n 1)"
}

clone_config() {
  if [ -d "$CONFIG_DIR/.git" ]; then
    info "更新已有配置：$CONFIG_DIR"
    if ! git -C "$CONFIG_DIR" pull --ff-only; then
      warn "配置更新失败（可能本地有未提交改动），继续使用现有配置"
    fi
    return
  fi

  local backup=""
  if [ -e "$CONFIG_DIR" ]; then
    backup="${CONFIG_DIR}.bak.$(date +%Y%m%d-%H%M%S)"
    mv "$CONFIG_DIR" "$backup"
    ok "已备份原配置到 $backup"
  fi

  mkdir -p "$(dirname "$CONFIG_DIR")"
  info "克隆配置到 $CONFIG_DIR"
  if ! git clone "$REPO_URL" "$CONFIG_DIR"; then
    rm -rf "$CONFIG_DIR"
    if [ -n "$backup" ] && [ -d "$backup" ]; then
      mv "$backup" "$CONFIG_DIR"
      warn "已恢复原配置"
    fi
    die "配置克隆失败，请检查仓库地址或网络"
  fi
  ok "配置已就绪：$CONFIG_DIR"
}

sync_plugins() {
  [ "$SKIP_PLUGINS" -eq 1 ] && {
    warn "已跳过插件预装（--skip-plugins）"
    return 0
  }
  info "预装插件（首次可能较慢，失败也能在打开 nvim 后自动重试）…"
  if "$NVIM_BIN" --headless "+Lazy! install" +qa; then
    ok "插件预装完成"
  else
    warn "插件预装未完成；打开 nvim 后会自动继续"
  fi
}

printf '\n%s\n' "${C_BLUE}Neovim 配置安装${C_RESET}"
printf '%s\n\n' "仓库：$REPO_URL"

install_git
install_nvim
clone_config
sync_plugins

printf '\n%s\n' "${C_GREEN}安装完成${C_RESET}"
printf '  配置目录：%s\n' "$CONFIG_DIR"
printf '  Neovim  ：%s\n' "${NVIM_BIN:-nvim}"
printf '\n'
printf '接下来运行：nvim\n'
printf '首次启动会在后台补齐 LSP、Treesitter 解析器、ripgrep、字体和输入法工具。\n'
printf 'Nerd Font 安装后，请在终端里选择 Hack Nerd Font。\n'
printf '需要重试自动安装：在 Neovim 中执行 :NvimBootstrap\n\n'

if [ "$LAUNCH" -eq 1 ]; then
  exec "$NVIM_BIN"
fi
