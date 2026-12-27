#!/usr/bin/env bash
# Builds static OpenSSL for macOS 15 on Linux: openssl.sh <arm64|x86_64>. Prints its folder.
set -euo pipefail
arch=$1 v=4.1.1 sha=cb6a1080edd2f71fd0cf785d57df479fe67998aa166151f407cb50e50db8fc62
out=${XDG_CACHE_HOME:-$HOME/.cache}/nanotes-mac-openssl/$v-$arch
if [[ ! -d $out ]]; then
  work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
  curl -fsSL --retry 3 --max-time 300 -o "$work/o.tgz" "https://github.com/openssl/openssl/releases/download/openssl-$v/openssl-$v.tar.gz"
  echo "$sha  $work/o.tgz" | sha256sum -c --quiet
  mkdir -p "$work/src" "$work/out/lib"
  tar xzf "$work/o.tgz" -C "$work/src" --strip-components 1
  (cd "$work/src"
   export CC="clang --target=$arch-apple-macos15.0 -isysroot $MAC_SDK" AR=llvm-ar RANLIB=llvm-ranlib
   ./Configure "darwin64-$arch-cc" no-shared no-tests no-apps no-docs no-module --prefix=/usr/local --openssldir=/private/etc/ssl
   make -j6 build_libs) >"$work/log" 2>&1 || { tail -30 "$work/log" >&2; exit 1; }
  cp "$work"/src/lib{ssl,crypto}.a "$work/out/lib/"
  cp -r "$work/src/include" "$work/src/LICENSE.txt" "$work/out/"
  mkdir -p "$(dirname "$out")"; mv -T "$work/out" "$out"
fi
echo "$out"
