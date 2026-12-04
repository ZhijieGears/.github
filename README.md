# ZhijieGears/.github

Shared CI of the Gear repositories.

| Workflow | For | Does |
| --- | --- | --- |
| [`go-gear.yml`](.github/workflows/go-gear.yml) | Go Gears | generated code matches the contract; modules tidy; vet; tests with the race detector; no breaking contract change without a new major version (oasdiff, against the last release); on a `v*` tag: the tag equals the contract's `info.version`, then Linux amd64 and arm64 binaries, the contract, the manifest and checksums are published as a release |

Expected layout: `go.mod` at the root, `contract/openapi.yaml`, `gen/` generated from it, `cmd/gear-<name>/`. A Gear calls it with:

```yaml
on: {push: {branches: [main], tags: ['v*']}, pull_request: {}}
jobs: {gear: {uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main, permissions: {contents: write}}}
```
