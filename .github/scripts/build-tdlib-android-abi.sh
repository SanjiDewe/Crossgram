#!/usr/bin/env bash

set -euo pipefail

ANDROID_SDK_ROOT=${1:?Android SDK root is required}
ANDROID_NDK_VERSION=${2:?Android NDK version is required}
OPENSSL_INSTALL_DIR=${3:?OpenSSL install directory is required}
ANDROID_API_LEVEL=${4:?Android API level is required}
ABI=${5:?Android ABI is required}
PARALLEL_LEVEL=${CMAKE_BUILD_PARALLEL_LEVEL:-2}
RESOURCE_LOG=${RESOURCE_LOG:-tdlib-resource.log}

# Keep the official environment validation intact. This wrapper only selects the
# dedicated source-generation target instead of building every host library.
source ./check-environment.sh

test -d "$ANDROID_SDK_ROOT"
test -d "$OPENSSL_INSTALL_DIR/$ABI"

ANDROID_SDK_ROOT="$(cd "$ANDROID_SDK_ROOT" && pwd -P)"
ANDROID_NDK_ROOT="$ANDROID_SDK_ROOT/ndk/$ANDROID_NDK_VERSION"
OPENSSL_INSTALL_DIR="$(cd "$OPENSSL_INSTALL_DIR" && pwd -P)"
PATH="$ANDROID_SDK_ROOT/cmake/3.22.1/bin:$PATH"

# Keep build evidence separate from the official TDLib source and build
# commands. This gives CI a live CPU/RAM/disk trace when a native build is
# slow or terminated before the final library is produced.
(
  while true; do
    {
      date -u +"%Y-%m-%dT%H:%M:%SZ"
      echo "-- memory --"
      free -h
      echo "-- disk --"
      df -h .
      echo "-- processes --"
      ps -eo pid,comm,%cpu,%mem,rss --sort=-rss | head -n 15
      echo
    } >> "$RESOURCE_LOG" 2>&1
    sleep 30
  done
) &
RESOURCE_MONITOR_PID=$!
cleanup() {
  kill "$RESOURCE_MONITOR_PID" 2>/dev/null || true
  if command -v ccache >/dev/null 2>&1; then
    {
      echo "-- ccache --"
      ccache --show-stats
    } >> "$RESOURCE_LOG" 2>&1 || true
  fi
}
trap cleanup EXIT

CMAKE_LAUNCHER_ARGS=()
if command -v ccache >/dev/null 2>&1; then
  CMAKE_LAUNCHER_ARGS+=(
    -DCMAKE_C_COMPILER_LAUNCHER=ccache
    -DCMAKE_CXX_COMPILER_LAUNCHER=ccache
  )
fi

echo "Generating TDLib cross-compilation sources only..."
mkdir -p build-native-JSON
# Do not set TD_GENERATE_SOURCE_FILES here. In the official CMake project that
# option adds prepare_cross_compiling to the default ALL target, which causes a
# full host TDLib build before the requested generation target runs. Invoking
# the official target explicitly keeps generation bounded to its dependencies.
cmake -S . -B build-native-JSON \
  -DCMAKE_BUILD_TYPE=Release \
  -DTD_ANDROID_JSON=ON \
  "${CMAKE_LAUNCHER_ARGS[@]}"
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
  -DTD_ANDROID_JSON=ON \
  "${CMAKE_LAUNCHER_ARGS[@]}"
cmake --build "$BUILD_DIR" --target tdjson --parallel "$PARALLEL_LEVEL"

OUTPUT_DIR="tdlib/libs/$ABI"
mkdir -p "$OUTPUT_DIR"
cp "$BUILD_DIR/td/libtdjson.so" "$OUTPUT_DIR/libtdjson.so.debug"
"$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/$HOST_ARCH/bin/llvm-strip" \
  --strip-debug --strip-unneeded \
  "$OUTPUT_DIR/libtdjson.so.debug" \
  -o "$OUTPUT_DIR/libtdjson.so"

echo "TDLib JSON build completed for $ABI."
