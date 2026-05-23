#!/usr/bin/env bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'
REPO="https://github.com/kains2866/apple-ocr-mcp"

echo "=== Apple OCR MCP Installer ==="
echo ""

# ── macOS check ──
if [[ "$(uname)" != "Darwin" ]]; then
    echo -e "${RED}Error: macOS required. Apple Vision is only available on macOS.${NC}"
    exit 1
fi

# ── Python check ──
if ! command -v python3 &>/dev/null; then
    echo -e "${RED}Error: python3 not found. Install Python 3.8+ from https://python.org${NC}"
    exit 1
fi
echo -e "${GREEN}✓ python3 $(python3 -c 'import sys; print(sys.version.split()[0])')${NC}"

ARCH=$(uname -m)
DO_DOWNLOAD=false
VERSION_TAG="latest/download"
DO_GLOBAL=false

# ── Parse args ──
for arg in "$@"; do
    case "$arg" in
        --download)
            DO_DOWNLOAD=true
            ;;
        --download=*)
            DO_DOWNLOAD=true
            VERSION_TAG="download/${arg#*=}"
            ;;
        --global)
            DO_GLOBAL=true
            ;;
    esac
done

# ── Acquire OCR binary ──
if [[ -f "./ocr" ]]; then
    echo -e "${GREEN}✓ ocr binary exists ($(file ./ocr 2>/dev/null | cut -d: -f2- || echo $ARCH)), skipping${NC}"
elif [[ "$DO_DOWNLOAD" == "true" ]]; then
    DL_URL="${REPO}/releases/${VERSION_TAG}/ocr-${ARCH}"
    echo "Downloading ${DL_URL} ..."
    if command -v curl &>/dev/null; then
        curl -L -o ocr "$DL_URL"
    elif command -v wget &>/dev/null; then
        wget -O ocr "$DL_URL"
    else
        echo -e "${RED}Error: neither curl nor wget found.${NC}"
        exit 1
    fi
    chmod +x ocr
    echo -e "${GREEN}✓ ocr downloaded ($ARCH)${NC}"
elif command -v swiftc &>/dev/null; then
    echo "Compiling ocr.swift → ocr ($ARCH)..."
    swiftc -o ocr ocr.swift
    chmod +x ocr
    echo -e "${GREEN}✓ ocr compiled ($ARCH)${NC}"
else
    echo -e "${YELLOW}swiftc not found. Options:${NC}"
    echo ""
    echo "  1. Install Xcode Command Line Tools and re-run:"
    echo "     xcode-select --install"
    echo ""
    echo "  2. Download pre-built binary from GitHub Releases:"
    echo "     ./install.sh --download"
    echo ""
    exit 1
fi

# ── Global install ──
if [[ "$DO_GLOBAL" == "true" ]]; then
    INSTALL_DIR="$HOME/.claude/mcp-servers/apple-ocr"
    mkdir -p "$INSTALL_DIR"
    cp server.py ocr .mcp.json "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR/ocr"
    echo -e "${GREEN}✓ Installed to $INSTALL_DIR${NC}"
    echo ""
    echo "Make sure your Claude Code settings include:"
    echo '  "enabledMcpjsonServers": ["apple-ocr"]'
fi

# ── Done ──
echo ""
echo -e "${GREEN}=== Done ===${NC}"
echo ""
echo "Usage:"
echo "  Project-local:  just open this directory in Claude Code"
echo "  Global install:  ./install.sh --global"
echo "  Pre-built binary: ./install.sh --download"
echo ""
echo "  Test:  ./ocr /path/to/image.jpg"
