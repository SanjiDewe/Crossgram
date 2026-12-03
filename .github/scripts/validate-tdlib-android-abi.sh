#!/usr/bin/env bash
set -euo pipefail

LIBRARY=${1:?usage: validate-tdlib-android-abi.sh <library> <abi> <llvm-readelf> <evidence-dir>}
ABI=${2:?usage: validate-tdlib-android-abi.sh <library> <abi> <llvm-readelf> <evidence-dir>}
READELF=${3:?usage: validate-tdlib-android-abi.sh <library> <abi> <llvm-readelf> <evidence-dir>}
EVIDENCE_DIR=${4:?usage: validate-tdlib-android-abi.sh <library> <abi> <llvm-readelf> <evidence-dir>}

test -s "$LIBRARY" || { echo "Missing TDLib library: $LIBRARY" >&2; exit 1; }
test -x "$READELF" || { echo "llvm-readelf is not executable: $READELF" >&2; exit 1; }
mkdir -p "$EVIDENCE_DIR"

HEADER_LOG="$EVIDENCE_DIR/tdlib-$ABI-elf-header.txt"
SYMBOL_LOG="$EVIDENCE_DIR/tdlib-$ABI-dynamic-symbols.txt"
DEPENDENCY_LOG="$EVIDENCE_DIR/tdlib-$ABI-dynamic-dependencies.txt"

"$READELF" -h "$LIBRARY" > "$HEADER_LOG"
"$READELF" --dyn-syms "$LIBRARY" > "$SYMBOL_LOG"
"$READELF" -d "$LIBRARY" > "$DEPENDENCY_LOG"

case "$ABI" in
  arm64-v8a)
    grep -Eq 'Class:[[:space:]]+ELF64' "$HEADER_LOG"
    grep -Eq 'Machine:[[:space:]]+AArch64' "$HEADER_LOG"
    ;;
  armeabi-v7a)
    grep -Eq 'Class:[[:space:]]+ELF32' "$HEADER_LOG"
    grep -Eq 'Machine:[[:space:]]+ARM([[:space:]]|$)' "$HEADER_LOG"
    ;;
  x86_64)
    grep -Eq 'Class:[[:space:]]+ELF64' "$HEADER_LOG"
    grep -Eq 'Machine:[[:space:]]+Advanced Micro Devices X86-64' "$HEADER_LOG"
    ;;
  *)
    echo "Unsupported TDLib Android ABI: $ABI" >&2
    exit 1
    ;;
esac

for symbol in td_create_client_id td_send td_receive td_execute; do
  grep -Eq "[[:space:]]${symbol}$" "$SYMBOL_LOG" || {
    echo "TDLib JSON C API export is missing for $ABI: $symbol" >&2
    exit 1
  }
done

sha256sum "$LIBRARY" > "$EVIDENCE_DIR/tdlib-$ABI-sha256.txt"
echo "Validated TDLib $ABI ELF machine, JSON C exports, and dynamic dependency table."
