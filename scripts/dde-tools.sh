#!/usr/bin/env bash
# dde-tools 统一入口。
# 用法：./scripts/dde-tools.sh <command> [args...]
#   check    检查 packages/library/ 可升级清单
#   prefetch 抓取 owner/repo tag 的 SRI hash
#   upgrade  批量升级 packages/library/
#   bump     替换指定 nix 文件里的 version/hash 字段（单包精确替换）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

[ "$#" -ge 1 ] || { echo "用法：$0 <check|prefetch|upgrade|bump> [args...]" >&2; exit 1; }

cmd="$1"
shift

case "$cmd" in
  check)    exec "$SCRIPT_DIR/check-updates.sh" "$@" ;;
  prefetch) exec "$SCRIPT_DIR/prefetch-src.sh" "$@" ;;
  upgrade)  exec "$SCRIPT_DIR/upgrade-library.sh" "$@" ;;
  bump)
    [ "$#" -ge 2 ] || { echo "用法：$0 bump <package> <new-version>" >&2; exit 1; }
    pkg="$1"; ver="$2"
    source "$SCRIPT_DIR/lib-common.sh"
    f="$LIBRARY_DIR/$pkg/default.nix"
    [ -f "$f" ] || die "包不存在：$f"
    owner="$(pkg_owner "$pkg")"
    repo="$(pkg_repo "$pkg")"
    hash="$(prefetch_sri "$owner" "$repo" "$ver")"
    cur="$(pkg_version "$pkg")"
    sed -i \
      -e "s|version = \"$cur\";|version = \"$ver\";|" \
      -e "s|rev = \"$cur\";|rev = \"$ver\";|" \
      -e 's|hash = "sha256-[^"]*";|hash = "'"$hash"'";|' \
      "$f"
    echo "bumped $pkg -> $ver (hash=$hash)"
    ;;
  *)
    echo "未知命令：$cmd（支持 check|prefetch|upgrade|bump）" >&2
    exit 1
    ;;
esac
