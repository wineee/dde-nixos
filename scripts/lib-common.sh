#!/usr/bin/env bash
# 共享库：为 dde-tools 脚本提供公共函数。
# 约定：
#   - 从仓库根目录调用，SCRIPT_DIR 一律推导为 <repo>/scripts。
#   - 只依赖 git / gh / nix / nix-prefetch-url / nix hash。
#   - 不设置任何代理环境变量（本机 egress 由 net-guard 决定）。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

LIBRARY_DIR="$REPO_ROOT/packages/library"

log()  { printf '%s\n' "$*" >&2; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# 列出 packages/library/ 下所有包目录名（按目录名排序）。
library_package_names() {
  local d
  for d in "$LIBRARY_DIR"/*/; do
    [ -d "$d" ] || continue
    basename "$d"
  done | sort
}

# 从包的 default.nix 里读取一个字符串属性（版本、owner、repo 等）。
# 用法：pkg_attr <pkgname> <attr>   # 返回属性值或空串
pkg_attr() {
  local pkg="$1" attr="$2" f="$LIBRARY_DIR/$pkg/default.nix"
  [ -f "$f" ] || die "包 $pkg 不存在：$f"
  sed -n -E "s/^[[:space:]]*${attr}[[:space:]]*=[[:space:]]*\"([^\"]+)\".*/\\1/p" "$f" | head -n1
}

# 解析版本：优先 version = "..."，其次 rev = "..."。
pkg_version() {
  local pkg="$1"
  local v
  v="$(pkg_attr "$pkg" version)"
  [ -n "$v" ] || v="$(pkg_attr "$pkg" rev)"
  printf '%s' "$v"
}

# 解析 repo 名：优先 repo = "..."，其次 repo = pname;（取 pname 字面量）。
pkg_repo() {
  local pkg="$1"
  local r
  r="$(pkg_attr "$pkg" repo)"
  if [ -z "$r" ]; then
    r="$(pkg_attr "$pkg" pname)"
  fi
  printf '%s' "$r"
}

# 解析 owner：优先 owner = "..."；缺省 linuxdeepin。
pkg_owner() {
  local pkg="$1"
  local o
  o="$(pkg_attr "$pkg" owner)"
  [ -n "$o" ] || o="linuxdeepin"
  printf '%s' "$o"
}

# 取指定仓库的最新 tag 名。
# GitHub tags API 返回顺序不是版本序（历史 v-prefix tag、Debian 修订号都会干扰），
# 这里过滤掉 v 前缀 tag 后按版本序取最大；无 tag 时输出空串。
# DDE/DTK 仓库现行 tag 均不带 v 前缀，历史 v 前缀 tag 予以忽略。
gh_latest_tag() {
  local repo="$1"
  gh api "repos/$repo/tags?per_page=100" --jq '.[].name' 2>/dev/null \
    | grep -vE '^[vV]' \
    | grep -vE '^$' \
    | sort -V \
    | tail -n1
}

# 用 nix-prefetch-url 抓 archive/<rev>.tar.gz 并返回 SRI 形式的 sha256。
# 注意：fetchFromGitHub 抓的是 archive/<rev>.tar.gz，与 refs/tags 一致。
prefetch_sri() {
  local owner="$1" repo="$2" rev="$3" url hash b32
  url="https://github.com/$owner/$repo/archive/$rev.tar.gz"
  log "  prefetch: $url"
  b32="$(nix-prefetch-url --unpack --name "${repo}-${rev}" "$url" 2>/dev/null)"
  hash="$(nix hash to-sri --type sha256 "$b32" 2>/dev/null)"
  printf '%s' "$hash"
}
