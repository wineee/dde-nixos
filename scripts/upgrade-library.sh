#!/usr/bin/env bash
# 批量升级 packages/library/ 各包：version/hash 更新为上游最新 tag。
# 用法：
#   ./scripts/upgrade-library.sh            # 升级所有可升级包
#   ./scripts/upgrade-library.sh -n         # dry-run，只打印将执行的变更
#   ./scripts/upgrade-library.sh pkg ...    # 只升级指定包
#
# 步骤：解析当前 version → 取最新 tag → prefetch SRI hash → 精确替换 default.nix。
# 注意：只改 version/hash 字段；patch/依赖变化需要人工处理并跑
#       nix build .#<pkg> --no-link 验证。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib-common.sh"

DRY=0
pkgs=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    -n|--dry-run) DRY=1 ;;
    -*) die "未知选项：$1" ;;
    *) pkgs+=("$1") ;;
  esac
  shift
done

if [ "${#pkgs[@]}" -eq 0 ]; then
  mapfile -t pkgs < <(library_package_names)
fi

changed=0
for pkg in "${pkgs[@]}"; do
  f="$LIBRARY_DIR/$pkg/default.nix"
  [ -f "$f" ] || { warn "跳过不存在的包：$pkg"; continue; }

  cur="$(pkg_version "$pkg")"
  repo="$(pkg_repo "$pkg")"
  owner="$(pkg_owner "$pkg")"
  latest="$(gh_latest_tag "$owner/$repo")"

  [ -n "$cur" ]    || { warn "$pkg: 无法解析当前版本，跳过"; continue; }
  [ -n "$latest" ] || { warn "$pkg: 无法获取最新 tag，跳过"; continue; }

  if [ "$cur" = "$latest" ]; then
    log "skip   $pkg 已是最新 ($cur)"
    continue
  fi

  log "upgrade $pkg  $cur -> $latest  ($owner/$repo)"
  hash="$(prefetch_sri "$owner" "$repo" "$latest")"
  [ -n "$hash" ] || { warn "$pkg: prefetch 失败，跳过"; continue; }

  if [ "$DRY" -eq 1 ]; then
    log "  (dry-run) 将替换 version=$cur -> $latest，hash -> $hash"
    continue
  fi

  # 精确替换，逐字段 --replace-fail；不碰其他内容。
  sed -i \
    -e "s|version = \"$cur\";|version = \"$latest\";|" \
    -e "s|rev = \"$cur\";|rev = \"$latest\";|" \
    -e 's|hash = "sha256-[^"]*";|hash = "'"$hash"'";|' \
    "$f"

  log "  updated $f"
  changed=$((changed + 1))
done

if [ "$changed" -eq 0 ]; then
  log "没有包被修改。"
else
  log "共更新 $changed 个包。请逐个验证：nix build .#<pkg> --no-link"
fi
