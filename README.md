# QMDHackage

Searchable QMD index of all Hackage package documentation for semantic search over Haskell libraries and their APIs.

## Overview

This project creates an isolated QMD index containing documentation for all 16,025 packages on Hackage. The documentation is sourced from Hoogle's text format (Haddock `--hoogle` output), providing clean, structured text with function signatures, types, and module documentation.

## Features

- **Complete Hackage coverage**: All packages, not just popular ones
- **Isolated database**: Separate from personal QMD collections via `XDG_CACHE_HOME`
- **Clean format**: Hoogle .txt files (better than scraping HTML)
- **Semantic search**: Optional vector embeddings for hybrid search
- **Wrapper script**: `qmd-hackage` for convenient access

## Installation

### Prerequisites

- [QMD](https://github.com/qmd-dev/qmd) installed at `~/.bun/bin/qmd`
- ~1.2 GB disk space for documentation + index
- Additional ~2-3 GB if generating embeddings

### Setup

```bash
cd ~/Code/Tharkun/QMDHackage
./setup.sh
```

The setup script will:
1. Download Hackage Hoogle documentation tarball (119 MB → 852 MB extracted)
2. Extract 16,025 documentation files
3. Index all files into isolated QMD database
4. Optionally generate vector embeddings for semantic search

## Usage

### Search (keyword-based)

```bash
./qmd-hackage search "parse json"
./qmd-hackage search "monad transformer" -c hackage
```

### Search (hybrid with embeddings)

After running embeddings (see Setup), use `query` for semantic search:

```bash
./qmd-hackage query "parse json structures"
./qmd-hackage vsearch "functional reactive programming"
```

### Get documentation

```bash
./qmd-hackage get qmd://hackage/aeson/2.2.3.0/doc/html/aeson.txt
```

### List files

```bash
./qmd-hackage ls hackage
```

## Architecture

### Directory Structure

```
QMDHackage/
├── README.md
├── setup.sh              # Setup script (download, index, embed)
├── qmd-hackage           # Wrapper script for isolated QMD access
├── .cache/               # Isolated QMD cache (XDG_CACHE_HOME)
│   └── qmd/
│       └── index.sqlite  # Hackage documentation index
└── hackage-docs/         # Downloaded Hoogle documentation
    └── {package}/
        └── {version}/
            └── doc/html/
                └── {package}.txt
```

### Database Isolation

The project uses `XDG_CACHE_HOME` to isolate the Hackage index from personal QMD collections:

- **Personal index**: `~/.cache/qmd/index.sqlite` (vault, clawd, openclaw-history)
- **Hackage index**: `~/Code/Tharkun/QMDHackage/.cache/qmd/index.sqlite`

The `qmd-hackage` wrapper sets `XDG_CACHE_HOME` automatically.

### Data Source

Documentation is sourced from Hackage's official Hoogle tarball:

- **URL**: `https://hackage.haskell.org/packages/hoogle.tar.gz`
- **Format**: Hoogle .txt files (Haddock `--hoogle` output)
- **Content**: Function signatures, types, module documentation
- **Coverage**: All packages on Hackage (~16,025 as of 2026-02-01)

## Stats

- **Total files**: 16,025 Hoogle documentation files
- **Index size**: ~500 MB (without embeddings)
- **With embeddings**: ~2.5 GB total
- **Indexed**: 2026-02-01

## Maintenance

### Update documentation

To refresh with latest Hackage packages:

```bash
cd ~/Code/Tharkun/QMDHackage
rm -rf hackage-docs hoogle.tar.gz
./setup.sh
```

### Re-index

```bash
cd ~/Code/Tharkun/QMDHackage
XDG_CACHE_HOME="$PWD/.cache" ~/.bun/bin/qmd collection remove hackage
./setup.sh
```

## Examples

### Find JSON parsing libraries

```bash
./qmd-hackage query "parse json data structures"
```

### Search for specific function

```bash
./qmd-hackage search "parseJSON" -c hackage
```

### Explore a package

```bash
./qmd-hackage get qmd://hackage/lens/5.2.3/doc/html/lens.txt
```

## Performance

- **Indexing time**: ~30 seconds for 16,025 files
- **Embedding time**: ~10-15 minutes (optional, enables semantic search)
- **Search latency**: <100ms for keyword, <500ms for hybrid

## Troubleshooting

### qmd not found

Ensure QMD is installed at `~/.bun/bin/qmd` or adjust the `QMD` variable in `qmd-hackage`.

### Permission denied

Make scripts executable:

```bash
chmod +x qmd-hackage setup.sh
```

### Out of space

The project requires ~1.2 GB minimum, ~3.5 GB with embeddings.

## License

Documentation content is sourced from Hackage and subject to individual package licenses.

## See Also

- [QMD](https://github.com/qmd-dev/qmd) - The search tool
- [Hackage](https://hackage.haskell.org/) - The Haskell package repository
- [Hoogle](https://hoogle.haskell.org/) - Haskell API search
