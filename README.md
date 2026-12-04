# ZhijieGears/.github

Gear 仓库共用的 CI。

| 工作流 | 给谁 | 做什么 |
| --- | --- | --- |
| [`go-gear.yml`](.github/workflows/go-gear.yml) | Go 的 Gear | 生成的代码与契约一致；模块整洁；vet；每个 Go 模块照 [`golangci.yml`](golangci.yml) 做 lint 与格式检查（launchpad `docs/quality/checks.md` 列的检查器；导出的标识符不要求文档注释，测试与 `bench/` 不跑 gosec）；每段注释写明出处（devkit 的 `commentcheck`，launchpad 代码怎样写第 10 节）；每个 Go 模块跑 govulncheck（只报代码真的调到的已知漏洞）；根模块（交出去的部分）的依赖只许宽松的许可证（go-licenses；它认不出的依赖人工核对后按模块与版本登记在 [`licenses.txt`](licenses.txt)，换了版本要重新核对）；带竞态检测跑测试；契约与上一次发布比没有破坏性改动，除非升了主版本（oasdiff）；打 `v*` 标签时：标签与契约的 `info.version` 一致，再把 Linux amd64 与 arm64 的可执行文件、契约、清单与校验和发布到 Release |

要求的布局：根上有 `go.mod`、`contract/openapi.yaml`，从它生成的 `gen/`，`cmd/gear-<名字>/`。Gear 这样调用：

```yaml
on: {push: {branches: [main], tags: ['v*']}, pull_request: {}}
jobs: {gear: {uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main, permissions: {contents: write}}}
```
