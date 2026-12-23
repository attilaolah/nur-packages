#!/usr/bin/env bash
set -eu

if [ "$#" -ne 1 ]; then
  echo 'Expected one commit message file' >&2
  exit 1
fi

case $1 in
  /*) message=$1 ;;
  *) message=$PWD/$1 ;;
esac

if [ ! -f "$message" ]; then
  echo 'Missing commit message file' >&2
  exit 1
fi

probe=$(mktemp -d "${TMPDIR:-/tmp}/committed-hook.XXXXXX")
probe=$(cd "$probe" && pwd -P)
trap 'rm -rf -- "$probe"' EXIT

if ! git show :./.committed.toml > "$probe/config.toml"; then
  echo 'Missing staged committed configuration' >&2
  exit 1
fi

# committed 1.1.12 cannot discover a SHA-256 repository.
# Reject a temporary directory inside any Git repository, including a bare one.
if env -i HOME="$probe" PATH="$PATH" git -C "$probe" rev-parse --git-dir >/dev/null 2>&1; then
  echo 'Temporary directory is inside a Git repository' >&2
  exit 1
fi

cd "$probe"
env -i HOME="$probe" PATH="$PATH" committed --config "$probe/config.toml" --commit-file "$message"
