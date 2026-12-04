# ZhijieGears/.github

Gear 仓库共用的 CI。

`go-gear.yml` 给 Go 的 Gear 用，`go-gear-data.yml` 发布 Gear 的数据包（见最后一节）。检查都在 [`go-gear-check.sh`](go-gear-check.sh) 里，本地与 CI 跑同一份：本地在 Gear 的克隆或 worktree 里运行 `bash <launchpad>/gears/共用库/.github/go-gear-check.sh`，默认只跑这个分支离开 `origin/main` 以来的改动牵涉到的步骤，`--all` 全部跑；CI 推 `main` 时跑这次推送牵涉到的，打 `v*` 标签时全部跑（发布前的完整检查，新公开的漏洞也在这时查出来）。

| 步骤 | 什么时候跑 |
| --- | --- |
| 生成的代码与契约一致；契约与上一次发布比没有破坏性改动，除非升了主版本（oasdiff） | 改了 `contract/`、`gen/` 或依赖 |
| 模块整洁；govulncheck（只报代码真的调到的已知漏洞）；根模块（交出去的部分）的依赖只许宽松的许可证（go-licenses；它认不出的依赖人工核对后按模块与版本登记在 [`licenses.txt`](licenses.txt)，换了版本要重新核对） | 改了 `go.mod` 或 `go.sum` |
| 每个 Go 模块照 [`golangci.yml`](golangci.yml) 做 lint 与格式检查（launchpad `docs/quality/checks.md` 列的检查器，含 govet；导出的标识符不要求文档注释，测试与 `bench/` 不跑 gosec）；每段注释写明出处（devkit 的 `commentcheck`，launchpad 代码怎样写第 10 节）；每个 Go 模块的测试 | 每次 |
| 竞态检测 | 调用时传 `race: true` 才开：只给有并发代码的仓库，无状态的 Gear 不开 |
| 标签与契约的 `info.version` 一致，再把 Linux amd64 与 arm64 的可执行文件、契约、清单与校验和发布到 Release | 打标签时 |

第一次推送、强制推送后找不到上一个提交时，按标签那样全部跑。

要求的布局：根上有 `go.mod`、`contract/openapi.yaml`，从它生成的 `gen/`，`cmd/gear-<名字>/`。Gear 这样调用：

```yaml
on: {push: {branches: [main], tags: ['v*']}}
jobs: {gear: {uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main, permissions: {contents: write}}}
```

## 数据包的发布

`go-gear-data.yml` 发布 Gear 自己的数据包（launchpad `docs/platform/gears.md` 3.3 节，格式与构建程序在 gearkit 的 `go/datapack`）。打标签 `data/<表>/<版本>` 时：

1. 用 `go run ./data/build build <表> data/<表>/sources dist` 从提交里存档的来源构建，不联网；构建出的版本要与标签一致。
2. `go run ./data/build release <表> dist/<表>.gpk` 核对 `gear.yaml` 的 `data:` 列的正是构建出的这一份（版本、大小、sha256、许可、署名）：测试按清单取数据包，这样测的就是要发布的这一份（构建时已放进缓存）；它印出的署名、许可与来源就是 Release 的说明，许可要求的署名由此随 Release 发出。
3. 跑每个 Go 模块的测试。
4. 把 `.gpk`、`sources.json`、来源原文与校验和发布到这个标签的 Release。

所以发一版数据包的顺序是：`go run ./data/build fetch <表> data/<表>/sources` 取回来源，构建，把新版本、大小与 sha256 写进 `gear.yaml`，提交，在这个提交上打标签推送。只有许可允许再分发的数据才发布，所以来源原文可以提交与随包发布。Gear 的 CI 这样加上它：

```yaml
on: {push: {branches: [main], tags: ['v*', 'data/**']}}
jobs:
  gear: {if: "!startsWith(github.ref, 'refs/tags/data/')", uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main, permissions: {contents: write}}
  data: {if: "startsWith(github.ref, 'refs/tags/data/')", uses: ZhijieGears/.github/.github/workflows/go-gear-data.yml@main, permissions: {contents: write}}
```
