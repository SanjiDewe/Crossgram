#!/usr/bin/env bash

set -euo pipefail

ANDROID_SDK_ROOT=${1:?Android SDK root is required}
ANDROID_NDK_VERSION=${2:?Android NDK version is required}
OPENSSL_INSTALL_DIR=${3:?OpenSSL install directory is required}
ANDROID_API_LEVEL=${4:?Android API level is required}
ABI=${5:?Android ABI is required}
PARALLEL_LEVEL=${CMAKE_BUILD_PARALLEL_LEVEL:-2}

# Keep the official environment validation intact. This wrapper only selects the
# dedicated source-generation target instead of building every host library.
source ./check-environment.sh

test -d "$ANDROID_SDK_ROOT"
test -d "$OPENSSL_INSTALL_DIR/$ABI"

ANDROID_SDK_ROOT="$(cd "$ANDROID_SDK_ROOT" && pwd -P)"
ANDROID_NDK_ROOT="$ANDROID_SDK_ROOT/ndk/$ANDROID_NDK_VERSION"
OPENSSL_INSTALL_DIR="$(cd "$OPENSSL_INSTALL_DIR" && pwd -P)"
PATH="$ANDROID_SDK_ROOT/cmake/3.22.1/bin:$PATH"

echo "Generating TDLib cross-compilation sources only..."
mkdir -p build-native-JSON
cmake -S . -B build-native-JSON \
  -DCMAKE_BUILD_TYPE=Release \
  -DTD_ANDROID_JSON=ON \
  -DTD_GENERATE_SOURCE_FILES=ON
cmake --build build-native-JSON \
  --target prepare_cross_compiling \
  --parallel "$PARALLEL_LEVEL"

echo "Building official TDLib JSON for $ABI..."
BUILD_DIR="build-$ANDROID_API_LEVEL-$ABI-JSON"
cmake -S . -B "$BUILD_DIR" \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_ROOT/build/cmake/android.toolchain.cmake" \
  -DOPENSSL_ROOT_DIR="$OPENSSL_INSTALL_DIR/$ABI" \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -GNinja \
  -DANDROID_ABI="$ABI" \
  -DANDROID_STL=c++_static \
  -DANDROID_PLATFORM="android-$ANDROID_API_LEVEL" \
  -DTD_ENABLE_PCH:BOOL=ON \
  -DTD_ANDROID_JSON=ON
cmake --build "$BUILD_DIR" --target tdjson --parallel "$PARALLEL_LEVEL"

OUTPUT_DIR="tdlib/libs/$ABI"
mkdir -p "$OUTPUT_DIR"
cp "$BUILD_DIR/td/libtdjson.so" "$OUTPUT_DIR/libtdjson.so.debug"
"$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/$HOST_ARCH/bin/llvm-strip" \
  --strip-debug --strip-unneeded \
  "$OUTPUT_DIR/libtdjson.so.debug" \
  -o "$OUTPUT_DIR/libtdjson.so"

echo "TDLib JSON build completed for $ABI."
