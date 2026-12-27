#!/usr/bin/env bash
# Builds the debug APK of the Blood app, or the signed one with --release. Needs nako-native's Android libraries and arm64 OpenSSL in NAKO_ANDROID_DEPS.
set -euo pipefail
umask 077
task=assembleDebug
if [[ ${1:-} == --release ]]; then task=assembleRelease; fi
cd "$(dirname "$0")/../blood"
lib=android/build/lib/arm64-v8a
deps=${NAKO_ANDROID_DEPS:-$HOME/.cache/nako-android-deps}
export ANDROID_HOME=${ANDROID_HOME:-$HOME/.local/share/android-toolchain/sdk}
mkdir -p "$lib"
cp "$deps"/lib/lib{ssl,crypto}.a "$lib/"
bash nako-native/android-view/build.sh nanotes.android "$lib"
../android/gradlew -p ../android-blood "$task"
