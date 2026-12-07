#!/usr/bin/env bash
# 对比 packages/library/ 各包当前版本与上游最新 tag，打印可升级清单。
# 用法：./scripts/check-updates.sh [pkg ...]
#   不带参数：扫描全部 library 包；带参数：只检查指定包。
# 需要 gh 已认证（gh api）。只读，不修改任何文件。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib-common.sh"

pkgs=()
if [ "$#" -eq 0 ]; then
  mapfile -t pkgs < <(library_package_names)
else
  pkgs=("$@")
fi

printf '%-22s %-16s %-16s %s\n' "package" "current" "latest" "owner/repo"
printf '%-22s %-16s %-16s %s\n' "-------" "-------" "------" "----------"

for pkg in "${pkgs[@]}"; do
  cur="$(pkg_version "$pkg")"
  [ -n "$cur" ] || { warn "$pkg: 无法解析版本，跳过"; continue; }

  repo="$(pkg_repo "$pkg")"
  owner="$(pkg_owner "$pkg")"
  latest="$(gh_latest_tag "$owner/$repo")"

  if [ -z "$latest" ]; then
    warn "$pkg: 获取 tag 失败"
    continue
  fi

  mark=""
  if [ "$cur" != "$latest" ]; then
    mark="  <-- upgrade"
  fi
  printf '%-22s %-16s %-16s %s%s\n' "$pkg" "$cur" "$latest" "$owner/$repo" "$mark"
done
