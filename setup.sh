#!/usr/bin/env bash
# Setup script for QMDHackage: Download, index, and embed Hackage documentation

set -e  # Exit on error

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
QMD="${QMD:-$HOME/.bun/bin/qmd}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE_DIR="$PROJECT_DIR/.cache"
DOCS_DIR="$PROJECT_DIR/hackage-docs"
TARBALL="$PROJECT_DIR/hoogle.tar.gz"
HOOGLE_URL="https://hackage.haskell.org/packages/hoogle.tar.gz"

# Verify QMD is available
if [ ! -x "$QMD" ]; then
    echo "Error: QMD not found at $QMD"
    echo "Install QMD or set QMD environment variable"
    exit 1
fi

echo -e "${BLUE}=== QMDHackage Setup ===${NC}"
echo "Project: $PROJECT_DIR"
echo "QMD: $QMD"
echo ""

# Step 1: Download Hoogle documentation
if [ -f "$TARBALL" ]; then
    echo -e "${YELLOW}[1/4]${NC} Hoogle tarball already exists, skipping download"
else
    echo -e "${BLUE}[1/4]${NC} Downloading Hackage Hoogle documentation (119 MB)..."
    curl -L "$HOOGLE_URL" -o "$TARBALL"
    echo -e "${GREEN}✓${NC} Downloaded"
fi

# Step 2: Extract documentation
if [ -d "$DOCS_DIR" ]; then
    echo -e "${YELLOW}[2/4]${NC} Documentation already extracted, skipping"
else
    echo -e "${BLUE}[2/4]${NC} Extracting documentation (852 MB)..."
    mkdir -p "$DOCS_DIR"
    tar -xzf "$TARBALL" -C "$DOCS_DIR"
    echo -e "${GREEN}✓${NC} Extracted $(find "$DOCS_DIR" -name "*.txt" | wc -l | tr -d ' ') files"
fi

# Step 3: Index documentation
echo -e "${BLUE}[3/4]${NC} Indexing documentation with QMD..."
export XDG_CACHE_HOME="$CACHE_DIR"

# Check if collection already exists
if $QMD status 2>/dev/null | grep -q "hackage"; then
    echo -e "${YELLOW}Collection 'hackage' already exists${NC}"
    read -p "Re-index? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Removing existing collection..."
        $QMD collection remove hackage
    else
        echo "Skipping indexing"
    fi
fi

# Index if needed
if ! $QMD status 2>/dev/null | grep -q "hackage"; then
    cd "$PROJECT_DIR"
    $QMD collection add hackage-docs --name hackage --mask "**/*.txt"
    echo -e "${GREEN}✓${NC} Indexed"
else
    echo -e "${YELLOW}Already indexed${NC}"
fi

# Step 4: Generate embeddings (optional)
echo ""
echo -e "${BLUE}[4/4]${NC} Generate vector embeddings for semantic search?"
echo "This enables hybrid/query search but takes ~10-15 minutes and ~2 GB space"
read -p "Generate embeddings? (y/N): " -n 1 -r
echo

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Generating embeddings..."
    $QMD embed
    echo -e "${GREEN}✓${NC} Embeddings generated"
else
    echo "Skipping embeddings (keyword search only)"
fi

# Summary
echo ""
echo -e "${GREEN}=== Setup Complete ===${NC}"
echo ""
echo "Usage:"
echo "  ./qmd-hackage search \"parse json\""
echo "  ./qmd-hackage query \"parse json structures\"  # (if embeddings generated)"
echo ""
echo "Index location: $CACHE_DIR/qmd/index.sqlite"
echo ""

# Show status
echo "QMD Status:"
$QMD status
