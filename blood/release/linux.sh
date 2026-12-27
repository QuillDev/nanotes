#!/usr/bin/env bash
# Runs inside Ubuntu 24.04, so the program works there and on anything newer.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive HOME=/tmp/home
mkdir -p "$HOME"
apt-get update -qq >/dev/null
apt-get install -y -qq clang lld git ca-certificates pkg-config libwayland-dev libxkbcommon-dev libxcb1-dev libharfbuzz-dev libfontconfig-dev libfreetype-dev libssl-dev >/dev/null
cp -r /src/blood /work && cd /work
/toolchain/blood pkg fetch
/toolchain/blood build desktop --release -o /out/nanotes
chown "$OWNER" /out/nanotes
