#!/usr/bin/env bash
# Exercise the real hook configuration without changing this repository's index.
set -eu

root=$(git rev-parse --show-toplevel)
probe=$(mktemp -d "${TMPDIR:-/tmp}/nix-lint-hooks.XXXXXX")
trap 'rm -rf "$probe"' EXIT
cd "$probe"
git init -q
cp "$root/.pre-commit-config.yaml" .
git add .pre-commit-config.yaml

expect_failure() {
  local hook=$1 finding=$2
  if prek run "$hook" >output 2>&1; then
    cat output
    echo "$hook unexpectedly passed" >&2
    exit 1
  fi
  cat output
  if ! grep -F "$finding" output; then
    echo "$hook failed without the expected finding" >&2
    exit 1
  fi
}

expect_success() {
  local hook=$1
  if ! prek run "$hook" >output 2>&1; then
    cat output
    echo "$hook unexpectedly failed" >&2
    exit 1
  fi
  cat output
}

# A tracked file with a leading dash and spaces exercises argument handling.
# Staged violations must be checked even when the working tree is clean.
printf 'false == false\n' > '-statix probe.nix'
git add -- '-statix probe.nix'
printf 'true\n' > '-statix probe.nix'
expect_failure statix bool_comparison
test "$(cat -- '-statix probe.nix')" = true
git add -- '-statix probe.nix'
printf 'false == false\n' > '-statix probe.nix'
expect_success statix
test "$(cat -- '-statix probe.nix')" = 'false == false'
git checkout -- '-statix probe.nix'

# Statix must read the staged config rather than unstaged working-tree edits.
printf 'false == false\n' > '-statix probe.nix'
printf 'disabled = []\n' > statix.toml
git add -- '-statix probe.nix' statix.toml
printf 'disabled = ["bool_comparison"]\n' > statix.toml
expect_failure statix bool_comparison
test "$(cat statix.toml)" = 'disabled = ["bool_comparison"]'
git add statix.toml
printf 'disabled = []\n' > statix.toml
expect_success statix
test "$(cat statix.toml)" = 'disabled = []'
printf 'true\n' > '-statix probe.nix'
printf 'disabled = []\n' > statix.toml
git add -- '-statix probe.nix' statix.toml

printf 'let unused = 1; in 2\n' > '-deadnix probe.nix'
git add -- '-deadnix probe.nix'
printf '2\n' > '-deadnix probe.nix'
expect_failure deadnix 'Unused let binding: unused'
test "$(cat -- '-deadnix probe.nix')" = 2
git add -- '-deadnix probe.nix'
printf 'let unused = 1; in 2\n' > '-deadnix probe.nix'
expect_success deadnix
test "$(cat -- '-deadnix probe.nix')" = 'let unused = 1; in 2'
git checkout -- '-deadnix probe.nix'

mkdir _sources
printf 'let unused = 1; in false == false\n' > _sources/generated.nix
git add _sources/generated.nix
for hook in statix deadnix; do
  prek run "$hook" --files _sources/generated.nix >output 2>&1
  if ! grep -F 'Skipped' output; then
    cat output
    echo "$hook did not skip the generated file" >&2
    exit 1
  fi
done
echo 'Lint hook probes passed.'
