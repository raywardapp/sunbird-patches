#!/usr/bin/env bash
# Builds the loaders and the wasm patcher in a patched Sunbird checkout, in Sunbird's nix develop shell.
# usage: compile.sh <patched Sunbird checkout>
# RAYWARD_PUBLIC_BASE, RAYWARD_RUNTIME_VERSION, RAYWARD_BUILD and RAYWARD_INDEX_PUBLIC_KEY must be set, because the
# patches compile them in.
set -euo pipefail

: "${RAYWARD_PUBLIC_BASE:?set RAYWARD_PUBLIC_BASE}" "${RAYWARD_RUNTIME_VERSION:?set RAYWARD_RUNTIME_VERSION}"
: "${RAYWARD_BUILD:?set RAYWARD_BUILD}" "${RAYWARD_INDEX_PUBLIC_KEY:?set RAYWARD_INDEX_PUBLIC_KEY}"
cd "$1"
nix --extra-experimental-features "nix-command flakes" develop -c bash -c '
set -euo pipefail
sysroot="$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
map=$(printf %q "-ffile-prefix-map=$(pwd -P)=.")
export CC_SHELL_ESCAPED_FLAGS=1 CFLAGS="${CFLAGS:-} $map" CXXFLAGS="${CXXFLAGS:-} $map"
env "BINDGEN_EXTRA_CLANG_ARGS_aarch64-linux-android=--target=aarch64-linux-android28 --sysroot=$sysroot" \
    "BINDGEN_EXTRA_CLANG_ARGS_armv7-linux-androideabi=--target=armv7-linux-androideabi28 --sysroot=$sysroot" \
    "BINDGEN_EXTRA_CLANG_ARGS_x86_64-linux-android=--target=x86_64-linux-android28 --sysroot=$sysroot" \
    cargo ndk -t arm64-v8a -t armeabi-v7a -t x86_64 -P 28 --link-builtins build --release -p phoenix-loader
cargo build --profile wasm -p patcher-web --target wasm32-unknown-unknown
wasm-bindgen --target web --out-dir target/rayward-web target/wasm32-unknown-unknown/wasm/patcher_web.wasm
'
