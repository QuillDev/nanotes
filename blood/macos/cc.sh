#!/usr/bin/env bash
# clang for build.sh: adds the macOS SDK, our OpenSSL and lld to what Blood asks for.
set -euo pipefail
args=() extra=() link=1
for a in "$@"; do
  case $a in
    -I/opt/homebrew/include) a=-I$MAC_OPENSSL/include ;;
    -L/opt/homebrew/lib) a=-L$MAC_OPENSSL/lib ;;
    -c|-E|-S|-fsyntax-only|--version|-v|-print-*|-dump*) link=0 ;;
  esac
  args+=("$a")
done
if [[ " $* " == *apple* ]]; then
  extra=(-isysroot "$MAC_SDK")
  if (( link )); then extra+=(-fuse-ld=lld); fi
fi
exec clang "${extra[@]}" "${args[@]}"
