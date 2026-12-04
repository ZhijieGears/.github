# ZhijieGears/.github

Shared CI of the Gear repositories.

| Workflow | For | Does |
| --- | --- | --- |
| [`go-gear.yml`](.github/workflows/go-gear.yml) | Go Gears | generated code matches the contract; modules tidy; vet; tests with the race detector; no breaking contract change without a new major version (oasdiff, against the last release); on a `v*` tag: the tag equals the contract's `info.version`, then Linux amd64 and arm64 binaries, the contract, the manifest and checksums are published as a release |

A Gear calls it with `uses: ZhijieGears/.github/.github/workflows/go-gear.yml@main` (example at the top of the file).
