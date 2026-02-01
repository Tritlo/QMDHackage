#!/usr/bin/env bash
# Setup script for QMDHackage: Download, index, and embed Hackage documentation

set -euo pipefail

# --- Configuration -----------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QMD="${QMD:-$HOME/.bun/bin/qmd}"
CACHE_DIR="$SCRIPT_DIR/.cache"
DOCS_DIR="$SCRIPT_DIR/hackage-docs"
TARBALL="$SCRIPT_DIR/hoogle.tar.gz"
HOOGLE_URL="https://hackage.haskell.org/packages/hoogle.tar.gz"

# Flags (override with environment variables or CLI args)
NON_INTERACTIVE="${NON_INTERACTIVE:-false}"
SKIP_EMBEDDINGS="${SKIP_EMBEDDINGS:-false}"
FORCE_REINDEX="${FORCE_REINDEX:-false}"
VERBOSE="${VERBOSE:-false}"

# Colors (disabled if not a terminal)
if [[ -t 1 ]]; then
    GREEN='\033[0;32m'
    BLUE='\033[0;34m'
    YELLOW='\033[1;33m'
    RED='\033[0;31m'
    NC='\033[0m'
else
    GREEN='' BLUE='' YELLOW='' RED='' NC=''
fi

# --- Helpers -----------------------------------------------------------------

log()  { echo -e "${BLUE}[$(date +%T)]${NC} $*"; }
warn() { echo -e "${YELLOW}[$(date +%T)] WARN:${NC} $*" >&2; }
err()  { echo -e "${RED}[$(date +%T)] ERROR:${NC} $*" >&2; }
ok()   { echo -e "${GREEN}✓${NC} $*"; }

vlog() { [[ "$VERBOSE" == "true" ]] && log "$@" || true; }

confirm() {
    local prompt="$1" default="${2:-N}"
    if [[ "$NON_INTERACTIVE" == "true" ]]; then
        [[ "$default" =~ ^[Yy] ]] && return 0 || return 1
    fi
    read -p "$prompt" -n 1 -r
    echo
    [[ $REPLY =~ ^[Yy]$ ]]
}

usage() {
    cat <<EOF
Usage: setup.sh [OPTIONS]

Download, index, and optionally embed Hackage documentation for QMD.

Options:
  -h, --help              Show this help
  -n, --non-interactive   Skip all prompts (use defaults)
  -f, --force-reindex     Force re-indexing even if collection exists
  -e, --with-embeddings   Generate embeddings without prompting
  -s, --skip-embeddings   Skip embeddings without prompting
  -v, --verbose           Verbose output

Environment:
  QMD                 Path to qmd binary (default: ~/.bun/bin/qmd)
  NON_INTERACTIVE     Set to 'true' to skip prompts
  SKIP_EMBEDDINGS     Set to 'true' to skip embedding step
  FORCE_REINDEX       Set to 'true' to force re-indexing

Examples:
  ./setup.sh                          # Interactive setup
  ./setup.sh -n -s                    # Non-interactive, skip embeddings
  ./setup.sh --force-reindex          # Force re-index existing collection
  NON_INTERACTIVE=true ./setup.sh     # Non-interactive via env
EOF
    exit 0
}

# --- Parse arguments ---------------------------------------------------------

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)            usage ;;
        -n|--non-interactive) NON_INTERACTIVE=true; shift ;;
        -f|--force-reindex)   FORCE_REINDEX=true; shift ;;
        -e|--with-embeddings) SKIP_EMBEDDINGS=false; WITH_EMBEDDINGS=true; shift ;;
        -s|--skip-embeddings) SKIP_EMBEDDINGS=true; shift ;;
        -v|--verbose)         VERBOSE=true; shift ;;
        *)
            err "Unknown option: $1"
            echo "Run './setup.sh --help' for usage"
            exit 1
            ;;
    esac
done

# --- Preflight checks -------------------------------------------------------

if [[ ! -x "$QMD" ]]; then
    err "QMD not found at $QMD"
    echo "Install QMD or set QMD environment variable"
    exit 1
fi

vlog "QMD: $QMD"
vlog "Project: $SCRIPT_DIR"

# Check disk space (~2 GB needed minimum)
available_mb=$(df -m "$SCRIPT_DIR" | awk 'NR==2 {print $4}')
if [[ "$available_mb" -lt 2000 ]]; then
    warn "Low disk space: ${available_mb}MB available, ~2GB recommended"
    if ! confirm "Continue anyway? (y/N) "; then
        exit 1
    fi
fi

echo -e "${BLUE}=== QMDHackage Setup ===${NC}"
echo ""

# --- Step 1: Download -------------------------------------------------------

if [[ -f "$TARBALL" ]]; then
    echo -e "${YELLOW}[1/4]${NC} Hoogle tarball already exists, skipping download"
    vlog "Tarball: $TARBALL ($(du -h "$TARBALL" | cut -f1))"
else
    echo -e "${BLUE}[1/4]${NC} Downloading Hackage Hoogle documentation (~119 MB)..."
    if ! curl -fL --retry 3 --retry-delay 5 --max-time 600 \
         --progress-bar "$HOOGLE_URL" -o "$TARBALL.tmp"; then
        err "Download failed"
        rm -f "$TARBALL.tmp"
        exit 1
    fi
    mv "$TARBALL.tmp" "$TARBALL"
    ok "Downloaded ($(du -h "$TARBALL" | cut -f1))"
fi

# Validate tarball integrity
vlog "Validating tarball..."
if ! tar -tzf "$TARBALL" >/dev/null 2>&1; then
    err "Tarball appears corrupted"
    echo "Delete it and re-run setup:"
    echo "  rm $TARBALL && ./setup.sh"
    exit 1
fi
vlog "Tarball OK"

# --- Step 2: Extract --------------------------------------------------------

if [[ -d "$DOCS_DIR" ]]; then
    file_count=$(find "$DOCS_DIR" -name "*.txt" | wc -l | tr -d ' ')
    echo -e "${YELLOW}[2/4]${NC} Documentation already extracted ($file_count files), skipping"
else
    echo -e "${BLUE}[2/4]${NC} Extracting documentation..."
    mkdir -p "$DOCS_DIR"
    if ! tar -xzf "$TARBALL" -C "$DOCS_DIR"; then
        err "Extraction failed"
        rm -rf "$DOCS_DIR"
        exit 1
    fi
    file_count=$(find "$DOCS_DIR" -name "*.txt" | wc -l | tr -d ' ')
    ok "Extracted $file_count files"
fi

# --- Step 3: Index -----------------------------------------------------------

echo -e "${BLUE}[3/4]${NC} Indexing documentation with QMD..."

# Set XDG_CACHE_HOME for all QMD commands in this script
run_qmd() {
    env XDG_CACHE_HOME="$CACHE_DIR" "$QMD" "$@"
}

collection_exists=false
if run_qmd status 2>/dev/null | grep -q "hackage"; then
    collection_exists=true
fi

if [[ "$collection_exists" == "true" ]]; then
    if [[ "$FORCE_REINDEX" == "true" ]]; then
        log "Removing existing collection (--force-reindex)..."
        run_qmd collection remove hackage
        collection_exists=false
    elif confirm "Collection 'hackage' already exists. Re-index? (y/N) "; then
        log "Removing existing collection..."
        run_qmd collection remove hackage
        collection_exists=false
    else
        echo -e "${YELLOW}Skipping indexing${NC}"
    fi
fi

if [[ "$collection_exists" == "false" ]]; then
    cd "$SCRIPT_DIR"
    run_qmd collection add hackage-docs --name hackage --mask "**/*.txt"

    # Validate indexed count
    indexed=$(run_qmd status 2>/dev/null | grep "hackage" -A 1 | grep "Files:" | awk '{print $2}' || echo "?")
    ok "Indexed ($indexed files)"

    if [[ "$indexed" != "?" && "$indexed" -lt "$file_count" ]]; then
        warn "Indexed $indexed files but found $file_count .txt files on disk"
    fi
fi

# --- Step 4: Embeddings (optional) ------------------------------------------

echo ""
if [[ "$SKIP_EMBEDDINGS" == "true" ]]; then
    echo -e "${YELLOW}[4/4]${NC} Skipping embeddings (--skip-embeddings)"
elif [[ "${WITH_EMBEDDINGS:-}" == "true" ]]; then
    echo -e "${BLUE}[4/4]${NC} Generating vector embeddings..."
    run_qmd embed
    ok "Embeddings generated"
elif confirm "[4/4] Generate vector embeddings for semantic search? (~10-15 min, ~2 GB) (y/N) "; then
    log "Generating embeddings..."
    run_qmd embed
    ok "Embeddings generated"
else
    echo "Skipping embeddings (keyword search only)"
    echo "Run later with: ./qmd-hackage embed"
fi

# --- Summary -----------------------------------------------------------------

echo ""
echo -e "${GREEN}=== Setup Complete ===${NC}"
echo ""
echo "Usage:"
echo "  ./qmd-hackage search \"parse json\""
if [[ "${WITH_EMBEDDINGS:-}" == "true" || "$SKIP_EMBEDDINGS" != "true" ]]; then
    echo "  ./qmd-hackage query \"parse json structures\"  # semantic search"
fi
echo "  ./qmd-hackage --help                           # all options"
echo ""
echo "Index: $CACHE_DIR/qmd/index.sqlite"
echo ""
run_qmd status
