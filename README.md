# ZhijieGears/.github

Gear 仓库共用的 CI。

`go-gear.yml` 给 Go 的 Gear 用。检查都在 [`go-gear-check.sh`](go-gear-check.sh) 里，本地与 CI 跑同一份：本地在 Gear 的克隆或 worktree 里运行 `bash <launchpad>/gears/共用库/.github/go-gear-check.sh`，默认只跑这个分支离开 `origin/main` 以来的改动牵涉到的步骤，`--all` 全部跑；CI 推 `main` 时跑这次推送牵涉到的，打 `v*` 标签时全部跑（发布前的完整检查，新公开的漏洞也在这时查出来）。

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
