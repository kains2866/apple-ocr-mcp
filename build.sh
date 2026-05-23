#!/usr/bin/env bash
set -euo pipefail

# Build release binaries for both architectures.
# Requires Xcode Command Line Tools (swiftc).

OUTPUT_DIR="${1:-release}"
ARM64="${OUTPUT_DIR}/ocr-arm64"
X86_64="${OUTPUT_DIR}/ocr-x86_64"
MIN_MACOS="10.15"

echo "=== Building Apple OCR MCP Release ==="
echo ""

if ! command -v swiftc &>/dev/null; then
    echo "Error: swiftc not found. Install Xcode Command Line Tools:"
    echo "  xcode-select --install"
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

echo "Building arm64 binary..."
swiftc -o "$ARM64" -target arm64-apple-macos${MIN_MACOS} -O ocr.swift
echo "  ✓ $ARM64  ($(file "$ARM64" | cut -d: -f2-))"

echo "Building x86_64 binary..."
swiftc -o "$X86_64" -target x86_64-apple-macos${MIN_MACOS} -O ocr.swift
echo "  ✓ $X86_64  ($(file "$X86_64" | cut -d: -f2-))"

# Copy runtime files
cp server.py .mcp.json "$OUTPUT_DIR/"

echo ""
echo "=== Done ==="
echo ""
echo "Release files in ${OUTPUT_DIR}/:"
ls -lh "$OUTPUT_DIR/" | grep -v '^total'
echo ""
echo "Next steps:"
echo "  1. Create a GitHub Release and upload these files"
echo "  2. Tag format: v1.0.0, v1.1.0, etc."
echo "  3. Users can then install with: ./install.sh --download"
