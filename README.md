# ZhijieGears/.github

Gear 仓库与共用库共用的 CI。

`go-gear.yml` 给 Go 的 Gear 用，`go-gear-data.yml` 发布 Gear 的数据包（见最后一节）。`go-gear.yml`：检查都由 devkit 的 [`gearcheck`](https://github.com/ZhijieGears/devkit#gearcheck) 做，本地与 CI 跑同一个，哪一步什么时候跑写在那里。CI 推 `main` 时跑这次推送牵涉到的步骤，打 `v*` 标签时全部跑（发布前的完整检查，新公开的漏洞也在这时查出来）并核对标签与契约的版本，通过后构建、发布 Release。调用时传 `race: true` 才开竞态检测：Gear 模板默认传，懒加载的单位几个请求同时第一次用到的测试要在它下面跑（launchpad `docs/platform/performance.md` 第 2 节）。`gear.yaml` 的 `build_tags` 里有要 C 库的标签时，传 `apt-packages: <空格分隔的 Ubuntu 包名>`，在 gearcheck 之前装上；gearcheck 对每个标签多跑一轮 lint 与测试（devkit 的 README）。发布的程序照常不带标签构建，要带标签的由项目自己编。
Release 里是 Linux amd64 与 arm64 的可执行文件、契约、清单与校验和。第一次推送、强制推送后找不到上一个提交时，按标签那样全部跑。
检查那一步设 `GOTOOLCHAIN=auto`：`go.mod` 写的 Go 比 gearcheck 要的旧时，自己取新的来跑检查；发布的程序仍用 `go.mod` 写的版本构建。存数据的 Gear（`gear.yaml` 有 `database`）的测试用运行器自带的 docker 起 PostgreSQL（gearkit 的 `go/database/dbtest`），不用另写什么。

要求的布局：根上有 `go.mod`、`contract/openapi.yaml`，从它生成的 `gen/`，`cmd/gear-<名字>/`。Gear 这样调用：

```yaml
on: {push: {branches: [main], tags: ['v*']}}
jobs: {gear: {uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main, permissions: {contents: write}}}
```

## 数据包的发布

`go-gear-data.yml` 发布 Gear 自己的数据包（launchpad `docs/platform/gears.md` 3.3 节，格式与构建程序在 gearkit 的 `go/datapack`）。打标签 `data/<表>/<版本>` 时：

1. 用 `go run ./data/build build <表> data/<表>/sources dist` 从提交里存档的来源构建，不联网：整张表一个包，或者按国家、按语言拆开的表（gearkit go/v0.3.0 起）每个单位一个包（`<表>-country-<CC>`、`<表>-lang-<语言>`、`<表>-common`）；构建出的每个包的版本都要与标签一致。
2. `go run ./data/build release <表> dist/<表>.gpk`（拆开的表是 `release <表> dist`）核对 `gear.yaml` 的 `data:` 列的正是构建出的这些包（版本、大小、sha256、许可、署名），一个不多一个不少；构建时包已放进缓存，按清单取数据包的测试（`datapack.Install`）测的就是要发布的这些；它印出的署名、许可与来源就是 Release 的说明，许可要求的署名由此随 Release 发出。
   编成 WASM 的别的语言的库这类原始文件（gearkit 的 `build.Recipe.File`，gearkit go/v0.4.0 起）没有来源目录：`go run ./data/build build <名字> dist` 按构建程序里钉住的网址与 sha256 下载源码与工具链，构建，结果的 sha256 要等于构建程序钉住的值（可复现）；版本是上游的版本，`release <名字> dist` 照样核对 `gear.yaml`，说明里列出每个输入。没有来源原文的存档。
3. 跑每个 Go 模块的测试。
4. 发布到这个标签的 Release：全部 `.gpk`（或那个原始文件），来源记录 `<表>-sources.json`，来源原文打成一个 `<表>-sources.tar.gz`（按名字排序、时间与属主固定，同样的来源得到同样的字节），与覆盖它们的一份 `SHA256SUMS`。先建 Release 与说明，再逐个上传附件，每个之间隔 1 秒，留在 GitHub 每分钟 80 个、每小时 500 个写请求的限额以内；碰到次级限流照 GitHub 的说明等（`Retry-After`，或到 `x-ratelimit-reset`，否则至少一分钟）再传，同一个附件最多五次。一个标签的附件要少于 500 个。

所以发一版数据包的顺序是：`go run ./data/build fetch <表> data/<表>/sources` 取回来源，构建，把新版本、大小与 sha256 写进 `gear.yaml`（gearkit go/v0.3.0 起用 `go run ./data/build list <表> <构建的目录> <仓库地址> gear.yaml`），提交，在这个提交上打标签推送。只有许可允许再分发的数据才发布，所以来源原文可以提交与随包发布。Gear 的 CI 这样加上它：

```yaml
on: {push: {branches: [main], tags: ['v*', 'data/**']}}
jobs:
  gear: {if: "!startsWith(github.ref, 'refs/tags/data/')", uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main, permissions: {contents: write}}
  data: {if: "startsWith(github.ref, 'refs/tags/data/')", uses: ZhijieGears/.github/.github/workflows/go-gear-data.yml@main, permissions: {contents: write}}
```

## 共用库的检查

`go-lib.yml` 给 devkit 与 gearkit 用（布局：Go 模块在 `go/`）：推 `main` 与打 `go/v*` 标签时跑 devkit 的 `gearcheck`——lint 与格式、注释的出处（commentcheck）、模块整洁、govulncheck、许可证、每个模块的测试，与本地跑的是同一个；推 `main` 时只跑这次推送牵涉到的步骤，打标签时全部跑。gearkit 用这里钉住的 gearcheck 版本；devkit 传 `self: true`，用自己这次提交里的 `go/cmd/gearcheck`，工具的改动当场检查自己。

```yaml
on: {push: {branches: [main], tags: ['go/v*']}}
jobs: {check: {uses: ZhijieGears/.github/.github/workflows/go-lib.yml@main}}   # devkit 加 with: {self: true}
```

标签的 CI 失败时不挪标签、不删标签：修好后发下一个末位版本。
