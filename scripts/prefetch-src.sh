#!/usr/bin/env bash
# 对指定 owner/repo 的 tag 抓源码并打印 SRI hash（fetchFromGitHub 用）。
# 用法：./scripts/prefetch-src.sh <owner/repo> [tag]
#   省略 tag 时取最新 tag。
# 示例：./scripts/prefetch-src.sh linuxdeepin/docparser 1.0.27

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib-common.sh"

[ "$#" -ge 1 ] || die "用法：$0 <owner/repo> [tag]"

repo_full="$1"
owner="${repo_full%%/*}"
repo="${repo_full#*/}"
[ "$repo" != "$repo_full" ] || die "参数应为 owner/repo 形式：$repo_full"

if [ "$#" -ge 2 ]; then
  tag="$2"
else
  tag="$(gh_latest_tag "$owner/$repo")"
  [ -n "$tag" ] || die "无法获取 $owner/$repo 的最新 tag"
fi

hash="$(prefetch_sri "$owner" "$repo" "$tag")"
[ -n "$hash" ] || die "prefetch 失败"

printf '\nowner = "%s"; repo = "%s"; rev = "%s";\nhash = "%s";\n' "$owner" "$repo" "$tag" "$hash"
