#!/bin/sh
# Builds lib/arm64-v8a/libmachine.so on a Linux machine.
# Needs git, patch, cmake, ninja-build, unzip and the Android NDK r28c
# (unpacked into ~/android-ndk-r28c, or say where with NDK=...).
# Run from anywhere:  sh build-machine.sh   — a second run picks up where the first stopped.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
NDK=${NDK:-$HOME/android-ndk-r28c}
W=${W:-$HOME/machine-work}
KIT_REV=afa99dbb8e60c0788121c8ea8f068274edf3bb7b
ENGINE_REV=dd8b15a05c584df1e527c291d3b3bb91a70b4324

[ -f "$NDK/build/cmake/android.toolchain.cmake" ] || { echo "no NDK at $NDK"; exit 1; }
mkdir -p "$W" && cd "$W"

echo "== 1/3 the engine's sources, pinned"
if [ ! -d kit ]; then
  git init -q kit
  git -C kit remote add origin https://github.com/duckduckgo/translate-kit
fi
git -C kit fetch -q --depth 1 origin $KIT_REV
git -C kit checkout -q $KIT_REV
cd kit
git submodule update --init --checkout --recursive third_party/cld2
git submodule update --init --checkout third_party/zstd
git submodule update --init --checkout third_party/translations
[ "$(git -C third_party/translations rev-parse HEAD)" = "$ENGINE_REV" ] || { echo "the engine is not the pinned revision"; exit 1; }
git -C third_party/translations submodule update --init --recursive \
  inference/3rd_party/ssplit-cpp \
  inference/marian-fork/src/3rd_party/sentencepiece \
  inference/marian-fork/src/3rd_party/intgemm \
  inference/marian-fork/src/3rd_party/ruy \
  inference/marian-fork/src/3rd_party/simd_utils
bash scripts/apply-engine-patches.sh
cd "$W"

echo "== 2/3 build (about an hour on two cores)"
cmake -G Ninja -S "$HERE/native" -B build-machine \
  -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-28 -DANDROID_STL=c++_static \
  -DCMAKE_BUILD_TYPE=Release -DKIT="$W/kit" > cmake.log 2>&1 || { tail -30 cmake.log; exit 1; }
ninja -C build-machine -j2 machine 2>&1 | tail -3

echo "== 3/3 done"
"$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip" --strip-unneeded build-machine/libmachine.so
mkdir -p "$HERE/lib/arm64-v8a"
cp build-machine/libmachine.so "$HERE/lib/arm64-v8a/libmachine.so"
ls -la "$HERE/lib/arm64-v8a/libmachine.so"
sha256sum "$HERE/lib/arm64-v8a/libmachine.so"
