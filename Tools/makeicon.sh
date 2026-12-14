#!/bin/bash
# Genera Resources/AppIcon.icns a partir de Resources/AppIcon.png
set -euo pipefail
cd "$(dirname "$0")/.."

SOURCE="Resources/AppIcon.png"
OUTPUT="Resources/AppIcon.icns"

if [ ! -f "$SOURCE" ]; then
    echo "No existe $SOURCE"
    exit 1
fi

TMP_DIR="$(mktemp -d)"
ICONSET="$TMP_DIR/AppIcon.iconset"
mkdir -p "$ICONSET"

# Todos los tamaños estándar de macOS (incluye @2x).
for spec in \
    "16 icon_16x16" \
    "32 icon_16x16@2x" \
    "32 icon_32x32" \
    "64 icon_32x32@2x" \
    "128 icon_128x128" \
    "256 icon_128x128@2x" \
    "256 icon_256x256" \
    "512 icon_256x256@2x" \
    "512 icon_512x512" \
    "1024 icon_512x512@2x"
do
    set -- $spec
    sips -z "$1" "$1" "$SOURCE" --out "$ICONSET/$2.png" >/dev/null
done

iconutil -c icns "$ICONSET" -o "$OUTPUT"
rm -rf "$TMP_DIR"
echo "Icono generado: $OUTPUT"
