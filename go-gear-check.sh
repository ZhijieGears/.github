#!/usr/bin/env bash
# The checks of a Go Gear, the same locally and in CI (go-gear.yml runs this file).
# Usage, from the Gear's clone or worktree:  bash <launchpad>/gears/共用库/.github/go-gear-check.sh [--all | --since REV] [--race]
#   default   steps the changes since the branch left origin/main need; --all every step; --since REV changes since REV
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OASDIFF=github.com/oasdiff/oasdiff@v1.41.0
GOLANGCI=github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v2.15.0
GOVULNCHECK=golang.org/x/vuln/cmd/govulncheck@v1.10.0
GOLICENSES=github.com/google/go-licenses/v2@v2.0.1
COMMENTCHECK=github.com/ZhijieGears/devkit/go/cmd/commentcheck@v0.1.1
ALLOWED_LICENSES=MIT,MIT-0,BSD-2-Clause,BSD-3-Clause,Apache-2.0,ISC,Zlib,CC0-1.0,PSF-2.0

mode=branch since="" race=""
while [ $# -gt 0 ]; do
  case "$1" in
    --all) mode=all; shift ;;
    --since) mode=since; since=$2; shift 2 ;;
    --race) race=-race; shift ;;
    *) echo "unknown argument $1" >&2; exit 2 ;;
  esac
done

step() { printf '\n== %s\n' "$*"; }
fail() { printf '::error::%s\n' "$*"; exit 1; }
modules() { git ls-files '*go.mod' | xargs -n1 dirname; }
digest() { git ls-files -co --exclude-standard -- "$@" | sort | xargs -r -d '\n' sha256sum | sha256sum; }

contract=true deps=true
if [ "$mode" != all ]; then
  if [ "$mode" = branch ]; then
    git fetch -q origin main 2>/dev/null || true
    since=$(git merge-base HEAD origin/main 2>/dev/null || true)
  fi
  if [ -n "$since" ] && git cat-file -e "$since^{commit}" 2>/dev/null; then
    files=$( (git diff --name-only "$since" HEAD; git diff --name-only HEAD; git ls-files --others --exclude-standard) | sort -u)
    deps=false contract=false
    if grep -qE '(^|/)go\.(mod|sum)$' <<<"$files"; then deps=true; fi
    if [ "$deps" = true ] || grep -qE '^(contract|gen)/' <<<"$files"; then contract=true; fi
  fi
fi
echo "contract steps: $contract; dependency steps: $deps"

if [ "$contract" = true ]; then
  step "generated code matches the contract"
  before=$(digest gen)
  go generate ./gen/...
  [ "$(digest gen)" = "$before" ] || fail "gen/ was out of date: go generate ./gen/... has rewritten it; commit the result"
  step "no breaking contract change without a new major version (oasdiff)"
  last=$(git describe --tags --abbrev=0 --match 'v*' HEAD^ 2>/dev/null || true)
  if [ -n "$last" ]; then
    base=$(mktemp)
    git show "$last:contract/openapi.yaml" >"$base"
    go run "$OASDIFF" breaking "$base" contract/openapi.yaml --fail-on MISSING-VERSION-BUMP
    rm -f "$base"
  else
    echo "no earlier release"
  fi
fi

if [ "$deps" = true ]; then
  step "modules are tidy"
  before=$(digest '*go.mod' '*go.sum')
  for m in $(modules); do (cd "$m" && go mod tidy && go mod verify >/dev/null); done
  [ "$(digest '*go.mod' '*go.sum')" = "$before" ] || fail "modules were not tidy: go mod tidy has rewritten them; commit the result"
  step "known vulnerabilities the code reaches (govulncheck)"
  for m in $(modules); do (cd "$m" && go run "$GOVULNCHECK" ./...); done
  step "licenses of what ships (go-licenses; hand-checked modules in licenses.txt)"
  ignore=""
  while read -r mod ver lic; do
    case "$mod" in '' | '#'*) continue ;; esac
    have=$(go list -m -f '{{.Version}}' "$mod" 2>/dev/null) || continue
    [ "$have" = "$ver" ] || fail "$mod is $have, but licenses.txt checked $ver: check its license again"
    case ",$ALLOWED_LICENSES," in *",$lic,"*) ;; *) fail "$mod $ver: $lic is not allowed" ;; esac
    ignore="$ignore --ignore $mod"
  done <"$here/licenses.txt"
  # shellcheck disable=SC2086
  go run "$GOLICENSES" check ./... --allowed_licenses="$ALLOWED_LICENSES" $ignore
fi

step "lint and format (golangci.yml)"
lint=(go run "$GOLANGCI")
if command -v golangci-lint >/dev/null && golangci-lint version 2>/dev/null | grep -q "version ${GOLANGCI##*@v} "; then lint=(golangci-lint); fi
for m in $(modules); do (cd "$m" && "${lint[@]}" run -c "$here/golangci.yml" ./...); done

step "comments name their source (commentcheck)"
go run "$COMMENTCHECK" .

step "tests"
for m in $(modules); do (cd "$m" && go test $race -count=1 ./...); done

printf '\nall checks passed\n'
