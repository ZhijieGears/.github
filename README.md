# ZhijieGears/.github

Gear 仓库共用的 CI。

`go-gear.yml` 给 Go 的 Gear 用：检查都由 devkit 的 [`gearcheck`](https://github.com/ZhijieGears/devkit#gearcheck) 做，本地与 CI 跑同一个，哪一步什么时候跑写在那里。CI 推 `main` 时跑这次推送牵涉到的步骤，打 `v*` 标签时全部跑（发布前的完整检查，新公开的漏洞也在这时查出来）并核对标签与契约的版本，通过后构建、发布 Release。调用时传 `race: true` 才开竞态检测：只给有并发代码的仓库。
Release 里是 Linux amd64 与 arm64 的可执行文件、契约、清单与校验和。第一次推送、强制推送后找不到上一个提交时，按标签那样全部跑。

要求的布局：根上有 `go.mod`、`contract/openapi.yaml`，从它生成的 `gen/`，`cmd/gear-<名字>/`。Gear 这样调用：

```yaml
on: {push: {branches: [main], tags: ['v*']}}
jobs: {gear: {uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main, permissions: {contents: write}}}
```
