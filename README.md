# QMDHackage

Searchable QMD index of all Hackage package documentation for semantic search over Haskell libraries and their APIs.

## Overview

This project creates an isolated QMD index containing documentation for every package on Hackage. The documentation is sourced from Hoogle's text format (Haddock `--hoogle` output), providing clean, structured text with function signatures, types, and module documentation.

## Features

- **Complete Hackage coverage**: All packages, not just popular ones
- **Isolated database**: Separate from personal QMD collections via `XDG_CACHE_HOME`
- **Clean format**: Hoogle .txt files (better than scraping HTML)
- **Semantic search**: Optional vector embeddings for hybrid search
- **Wrapper script**: `qmd-hackage` for convenient, isolated access
- **Automation-friendly**: Non-interactive mode for CI/scripting

## Installation

### Prerequisites

- [QMD](https://github.com/nickarora/qmd) installed (default: `~/.bun/bin/qmd`)
- `curl` for downloading documentation
- ~2 GB disk space (documentation + index)
- Additional ~2 GB if generating embeddings

### Quick Start

```bash
git clone <repo-url> && cd QMDHackage
./setup.sh
```

### Non-Interactive Setup

```bash
./setup.sh --non-interactive --skip-embeddings
```

### Setup Options

```
./setup.sh [OPTIONS]

Options:
  -h, --help              Show help
  -n, --non-interactive   Skip all prompts (use defaults)
  -f, --force-reindex     Force re-indexing even if collection exists
  -e, --with-embeddings   Generate embeddings without prompting
  -s, --skip-embeddings   Skip embeddings without prompting
  -v, --verbose           Verbose output

Environment:
  QMD                 Path to qmd binary (default: ~/.bun/bin/qmd)
  NON_INTERACTIVE     Set to 'true' to skip prompts
```

The setup script will:
1. Download Hackage Hoogle documentation tarball (~119 MB compressed, ~850 MB extracted)
2. Validate the download integrity
3. Extract documentation files
4. Index all files into an isolated QMD database
5. Optionally generate vector embeddings for semantic search

## Usage

```bash
# Keyword search
./qmd-hackage search "parse json"

# Semantic search (requires embeddings)
./qmd-hackage query "parse json structures"
./qmd-hackage vsearch "functional reactive programming"

# Get documentation for a specific package
./qmd-hackage get qmd://hackage/aeson/2.2.3.0/doc/html/aeson.txt

# List all indexed packages
./qmd-hackage ls hackage

# Check index status
./qmd-hackage status

# Generate embeddings later
./qmd-hackage embed

# Help
./qmd-hackage --help
```

### Discovery Workflow

```bash
# 1. Search for packages related to a concept
./qmd-hackage search "streaming"

# 2. Find the path from search results
# 3. Read the full documentation
./qmd-hackage get qmd://hackage/streaming/0.2.4.0/doc/html/streaming.txt
```

## Architecture

### Directory Structure

```
QMDHackage/
├── README.md
├── setup.sh              # Setup script (download, index, embed)
├── qmd-hackage           # Wrapper script for isolated QMD access
├── .gitignore
├── .cache/               # Isolated QMD cache [not tracked]
│   └── qmd/
│       └── index.sqlite  # Hackage documentation index
├── hackage-docs/         # Downloaded Hoogle documentation [not tracked]
│   └── {package}/
│       └── {version}/
│           └── doc/html/
│               └── {package}.txt
└── hoogle.tar.gz         # Downloaded tarball [not tracked]
```

### Database Isolation

The project uses `XDG_CACHE_HOME` to isolate the Hackage index from personal QMD collections. The environment variable is scoped to each QMD invocation only — it is never exported to the shell environment.

- **Personal index**: `~/.cache/qmd/index.sqlite`
- **Hackage index**: `<project>/.cache/qmd/index.sqlite`

Both `qmd-hackage` and `setup.sh` resolve paths relative to the script location, so the project is relocatable.

### Data Source

Documentation is sourced from Hackage's official Hoogle tarball:

- **URL**: `https://hackage.haskell.org/packages/hoogle.tar.gz`
- **Format**: Hoogle .txt files (Haddock `--hoogle` output)
- **Content**: Function signatures, types, module documentation
- **Coverage**: All packages on Hackage

> **Note**: The tarball is a point-in-time snapshot. Re-run setup to pick up new packages.

## Maintenance

### Update to Latest Packages

```bash
rm -f hoogle.tar.gz
rm -rf hackage-docs
./setup.sh --force-reindex
```

### Re-index Only (keep existing download)

```bash
./setup.sh --force-reindex
```

### Generate Embeddings Later

```bash
./qmd-hackage embed
```

## Performance

| Operation | Time | Notes |
|---|---|---|
| Download | ~2 min | 119 MB, depends on connection |
| Extract | ~10 sec | 850 MB on disk |
| Index | ~30 sec | ~16,000 files |
| Embed | ~10-15 min | Optional, enables semantic search |
| Keyword search | <100ms | Available immediately after indexing |
| Semantic search | <500ms | Requires embeddings |

## Known Limitations

- **Static snapshot**: Documentation reflects Hackage at download time, not live
- **No incremental updates**: Must re-download entire tarball to get new packages
- **One version per package**: Hoogle tarball contains only the latest indexed version
- **Embedding cost**: ~16,000 files × embedding API calls; may hit rate limits
- **No Haddock HTML**: Only Hoogle text format; no rendered documentation

## Troubleshooting

### qmd not found

```bash
# Check if qmd is installed
~/.bun/bin/qmd --version

# Or specify a custom path
QMD=/path/to/qmd ./setup.sh
QMD=/path/to/qmd ./qmd-hackage search "test"
```

### Corrupted download

```bash
rm hoogle.tar.gz
./setup.sh
```

### Permission denied

```bash
chmod +x qmd-hackage setup.sh
```

### Out of disk space

Minimum ~2 GB required. With embeddings: ~4 GB total.

### Embeddings fail or timeout

Run embeddings separately with retries:
```bash
./qmd-hackage embed
```

QMD will resume from where it left off.

## License

This project (scripts and documentation) is provided as-is. Package documentation content is sourced from Hackage and subject to individual package licenses.

## See Also

- [QMD](https://github.com/nickarora/qmd) — The search tool
- [Hackage](https://hackage.haskell.org/) — The Haskell package repository
- [Hoogle](https://hoogle.haskell.org/) — Haskell API search engine
