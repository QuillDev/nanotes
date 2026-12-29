#!/usr/bin/env bash
# clang for build.sh: adds the macOS SDK and lld to what Blood asks for.
set -euo pipefail
args=() extra=() link=1
for a in "$@"; do
  case $a in
    -c|-E|-S|-fsyntax-only|--version|-v|-print-*|-dump*) link=0 ;;
  esac
  args+=("$a")
done
if [[ " $* " == *apple* ]]; then
  extra=(-isysroot "$MAC_SDK")
  if (( link )); then extra+=(-fuse-ld=lld); fi
fi
exec clang "${extra[@]}" "${args[@]}"
