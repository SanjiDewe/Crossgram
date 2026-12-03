#!/usr/bin/env bash
set -euo pipefail

TDJSON_ROOT="${1:?usage: package-tdlib-apple-xcframework.sh <tdjson-root> <output-dir>}"
OUTPUT_DIR="${2:?usage: package-tdlib-apple-xcframework.sh <tdjson-root> <output-dir>}"
FRAMEWORKS_DIR="$OUTPUT_DIR/framework-slices"
XCFRAMEWORK="$OUTPUT_DIR/libtdjson.xcframework"

if [[ -e "$FRAMEWORKS_DIR" || -e "$XCFRAMEWORK" ]]; then
  echo "Output already exists; refusing to overwrite: $OUTPUT_DIR" >&2
  exit 1
fi
mkdir -p "$FRAMEWORKS_DIR"

for platform in iOS iOS-simulator macOS; do
  source_dir="$TDJSON_ROOT/$platform"
  source_binary="$source_dir/lib/libtdjson.dylib"
  source_headers="$source_dir/include/td/telegram"
  framework="$FRAMEWORKS_DIR/$platform/libtdjson.framework"

  test -s "$source_binary" || { echo "Missing official TDLib binary: $source_binary" >&2; exit 1; }
  test -s "$source_headers/td_json_client.h" || { echo "Missing TDLib JSON header: $source_headers/td_json_client.h" >&2; exit 1; }
  test -s "$source_headers/td_log.h" || { echo "Missing TDLib log header: $source_headers/td_log.h" >&2; exit 1; }

  mkdir -p "$framework/Headers/td/telegram" "$framework/Modules"
  cp "$source_binary" "$framework/libtdjson"
  cp "$source_headers/"*.h "$framework/Headers/td/telegram/"
  cat > "$framework/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>libtdjson</string>
  <key>CFBundleIdentifier</key><string>org.telegram.tdjson</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>libtdjson</string>
  <key>CFBundlePackageType</key><string>FMWK</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
</dict>
</plist>
PLIST
  cat > "$framework/Modules/module.modulemap" <<'MODULEMAP'
framework module TDJson {
  umbrella header "td/telegram/td_json_client.h"
  export *
  module * { export * }
}
MODULEMAP
  install_name_tool -id '@rpath/libtdjson.framework/libtdjson' "$framework/libtdjson"
done

xcodebuild -create-xcframework \
  -framework "$FRAMEWORKS_DIR/iOS/libtdjson.framework" \
  -framework "$FRAMEWORKS_DIR/iOS-simulator/libtdjson.framework" \
  -framework "$FRAMEWORKS_DIR/macOS/libtdjson.framework" \
  -output "$XCFRAMEWORK"

test -s "$XCFRAMEWORK/Info.plist"
echo "Packaged official TDLib as an iOS/macOS-compatible XCFramework: $XCFRAMEWORK"
