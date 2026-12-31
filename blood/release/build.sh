#!/usr/bin/env bash
# Builds every app for the version in package.json: build.sh <output folder>. Publishes nothing.
# Needs docker, bwrap, clang, lld, LLVM tools, makensis, dpkg-deb, rcodesign, a macOS SDK (MAC_SDK), the Windows SDK as
# cargo-xwin unpacks it (XWIN), the Android SDK, NANOTES_ANDROID_KEYSTORE with its password,
# and the Mac signing and notary keys in Nako's vault.
set -euo pipefail
: "${NANOTES_ANDROID_KEYSTORE:?}" "${NANOTES_ANDROID_KEYSTORE_PASSWORD:?}"
out=$(realpath -m "$1"); mkdir -p "$out"
cd "$(dirname "$0")/../.."
root=$PWD
v=$(jq -r .version package.json)
grep -qF "VERSION: str = \"$v\"" blood/core/update.blood || { echo "blood/core/update.blood has another version" >&2; exit 1; }
tools=${BLOOD_HOME:-$HOME/.blood/toolchains/v0.0.27}; blood=$tools/blood
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
chmod 755 "$work"

echo "linux"
mkdir -p "$work/src" "$work/bin"
git ls-files -z --recurse-submodules -- blood | tar --null -T - -cf - | tar xf - -C "$work/src"
docker run --rm -e OWNER="$(id -u):$(id -g)" -v "$work/src:/src:ro" -v "$tools:/toolchain:ro" -v "$work/bin:/out" ubuntu:24.04 bash /src/blood/release/linux.sh
t=$work/tar d=$work/deb
mkdir -p "$t/nanotes" "$d"/{DEBIAN,opt/NaNotes,usr/share/applications,usr/share/icons/hicolor/512x512/apps}
install -m755 "$work/bin/nanotes" "$t/nanotes/nanotes"
cp -r blood/desktop/fonts "$t/nanotes/fonts"
cp desktop/icons/icon.png "$t/nanotes.png"
cat >"$t/nanotes.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=NaNotes
Comment=Floating Markdown scratchpad backed by local files
Exec=nanotes
Icon=nanotes
Terminal=false
Categories=Utility;TextEditor;
StartupWMClass=nanotes
EOF
cp -r "$t/nanotes/." "$d/opt/NaNotes/"
cp "$t/nanotes.desktop" "$d/usr/share/applications/"
cp "$t/nanotes.png" "$d/usr/share/icons/hicolor/512x512/apps/"
cat >"$d/DEBIAN/control" <<EOF
Package: nanotes-desktop
Version: $v
Architecture: amd64
Maintainer: QuillDev
Section: utils
Priority: optional
Homepage: https://github.com/QuillDev/nanotes
Depends: libc6 (>= 2.38), libwayland-client0, libxkbcommon0, libxcb1, libharfbuzz0b, libfontconfig1, libfreetype6, xdg-utils, libglib2.0-bin
Description: A floating Markdown scratchpad backed by local files
EOF
printf '#!/bin/sh\nset -e\nln -sf /opt/NaNotes/nanotes /usr/bin/nanotes\n' >"$d/DEBIAN/postinst"
printf '#!/bin/sh\nset -e\nif [ "$1" = remove ] || [ "$1" = purge ]; then rm -f /usr/bin/nanotes; fi\n' >"$d/DEBIAN/postrm"
chmod -R u+rwX,go+rX "$t" "$d"; chmod 755 "$d"/DEBIAN/post*
tar --owner=0 --group=0 -czf "$out/nanotes_${v}_linux_x86_64.tar.gz" -C "$t" nanotes nanotes.desktop nanotes.png
dpkg-deb --root-owner-group -b "$d" "$out/NaNotes_${v}_amd64.deb"

echo "windows"
x=${XWIN:-$HOME/.cache/cargo-xwin/xwin}
(cd blood/windows && llvm-rc /fo nanotes_resources.lib nanotes.rc)
(cd blood
 LIB="$x/crt/lib/x86_64;$x/sdk/lib/um/x86_64;$x/sdk/lib/ucrt/x86_64" \
 INCLUDE="$x/crt/include;$x/sdk/include/ucrt;$x/sdk/include/um;$x/sdk/include/shared;$x/sdk/include/winrt" \
 CPATH="$x/crt/include:$x/sdk/include/ucrt:$x/sdk/include/um:$x/sdk/include/shared:$x/sdk/include/winrt" \
   "$blood" build desktop --opt 1 --target x86_64-pc-windows-msvc -o "$work/NaNotes.exe")
python3 -I blood/windows/no_console.py "$work/NaNotes.exe"
(cd blood/windows && makensis -V2 -DVERSION="$v" -DPROGRAM="$work/NaNotes.exe" -DOUT="$out/NaNotes_${v}_x64-setup.exe" installer.nsi)

echo "macos"
export MAC_SDK=${MAC_SDK:-$HOME/.local/share/mac-cross/MacOSX26.1.sdk}
mkdir "$work/sign"
install -m755 blood/macos/codesign.sh "$work/sign/codesign"
install -m755 blood/macos/cc.sh "$work/cc"
for arch in arm64 x86_64; do
  name=aarch64; if [[ $arch == x86_64 ]]; then name=x64; fi
  c=$work/$name/NaNotes.app/Contents
  mkdir -p "$c"/{MacOS,Resources}
  (cd blood && SDKROOT=$MAC_SDK BLOOD_CC=$work/cc bwrap --dev-bind / / --overlay-src /usr/bin --overlay-src "$work/sign" --ro-overlay /usr/bin \
    "$blood" build desktop --target "$arch-apple-macos15.0" -o "$c/MacOS/NaNotes")
  if llvm-otool -L "$c/MacOS/NaNotes" | tail -n +2 | grep -vE '^\s+(/System/|/usr/lib/)'; then echo "unbundled library" >&2; exit 1; fi
  cp -r blood/desktop/fonts "$c/Resources/fonts"
  cp desktop/icons/icon.icns "$c/Resources/"
  sed "s/@VERSION@/$v/" blood/macos/Info.plist >"$c/Info.plist"
  nako secret run NAKO_MACOS_DEVELOPER_ID_CERT -- nako secret run NAKO_MACOS_DEVELOPER_ID_KEY -- \
    nako secret run NAKO_MACOS_NOTARY_API_KEY -- bash blood/macos/sign.sh "$work/$name/NaNotes.app"
  chmod -R u+rwX,go+rX "$work/$name/NaNotes.app"
  tar --owner=0 --group=0 -czf "$out/NaNotes_${v}_$name.app.tar.gz" -C "$work/$name" NaNotes.app
done

echo "android"
export ANDROID_HOME=${ANDROID_HOME:-$HOME/.local/share/android-toolchain/sdk}
bash android-blood/build.sh --release
cp android-blood/app/build/outputs/apk/release/app-release.apk "$out/nanotes.apk"
cd "$root"; ls -l "$out"
