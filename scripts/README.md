# scripts

本目录收录 DDE 打包的常用操作脚本，均为 `bash` 实现、`set -euo pipefail`、
可从仓库根目录直接调用（`./scripts/<name>.sh`），也可通过
`scripts/dde-tools.sh <command>` 统一入口调用。

| 脚本 | 用途 |
|---|---|
| `dde-tools.sh` | 统一入口：`check` / `upgrade` / `prefetch` / `bump` |
| `lib-common.sh` | 共享库：包目录扫描、版本/tag/SRI hash 解析、GitHub 调用 |
| `check-updates.sh` | 对比 `packages/library/` 各包版本与上游最新 tag，打印可升级清单 |
| `prefetch-src.sh` | 对指定仓库/tag 用 `nix-prefetch-url` 抓 `archive/<rev>.tar.gz` 并输出 SRI hash |
| `upgrade-library.sh` | 批量升级 `packages/library/`：更新 `version` + `hash`，升级后提示验证 |

> 通用约定：所有脚本用 `gh api`（已认证）访问 GitHub；不设置任何代理变量；
> SRI hash 一律用 `nix hash to-sri --type sha256 <base32>` 转换（仓库 `fetchFromGitHub`
> 抓的是 `archive/<rev>.tar.gz`，不是 `refs/tags`，两者一致已实测）。
