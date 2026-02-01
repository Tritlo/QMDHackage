#!/usr/bin/env bash
# QMDHackage Experiments - Hoogle-like queries
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT="$SCRIPT_DIR/Experiments.md"
QMD="$SCRIPT_DIR/qmd-hackage"

# Clear previous results
cat > "$OUTPUT" << 'EOF'
# QMD Hackage Experiments

Testing Hoogle-like queries against the Hackage documentation index.

## Setup

Using `qmd-hackage` to query the hackage collection.

---

EOF

# Helper function to run a query and append to output
run_query() {
    local title="$1"
    local query="$2"
    local qmd_cmd="$3"
    
    echo "Running: $title"
    
    cat >> "$OUTPUT" << EOF

## $title

**Query:** \`$query\`

\`\`\`bash
$qmd_cmd
\`\`\`

**Results:**

\`\`\`
EOF
    
    # Run the command and capture output
    eval "$qmd_cmd" >> "$OUTPUT" 2>&1 || echo "(no results or error)" >> "$OUTPUT"
    
    cat >> "$OUTPUT" << 'EOF'
```

---
EOF
}

# Experiment 1: Type signature search
run_query \
    "Type Signature: (a -> b) -> f a -> f b" \
    "fmap signature" \
    "$QMD search 'a -> b -> f a -> f b' -n 5"

# Experiment 2: Function name search
run_query \
    "Function Name: traverse" \
    "traverse" \
    "$QMD search 'traverse' -n 5"

# Experiment 3: Concept search - Monad transformers
run_query \
    "Concept: Monad Transformers" \
    "monad transformer" \
    "$QMD search 'monad transformer' -n 5"

# Experiment 4: Type class search
run_query \
    "Type Class: Applicative" \
    "Applicative typeclass" \
    "$QMD search 'class Applicative' -n 5"

# Experiment 5: Module search
run_query \
    "Module: Data.List" \
    "Data.List functions" \
    "$QMD search 'Data.List' -n 5"

# Experiment 6: Specific function with context
run_query \
    "Function: foldl vs foldr" \
    "foldl foldr difference" \
    "$QMD search 'foldl foldr' -n 3"

# Experiment 7: Error handling
run_query \
    "Concept: Exception Handling" \
    "exception handling IO" \
    "$QMD search 'exception handling' -n 5"

# Experiment 8: Concurrency
run_query \
    "Concept: Concurrency Primitives" \
    "MVar STM concurrency" \
    "$QMD search 'MVar STM' -n 5"

# Experiment 9: Parser combinators
run_query \
    "Library: Parser Combinators" \
    "parser combinator" \
    "$QMD search 'parser combinator' -n 5"

# Experiment 10: Lens operations
run_query \
    "Library: Lens/Optics" \
    "lens getter setter" \
    "$QMD search 'lens optics' -n 5"

echo ""
echo "✓ Experiments complete. Results saved to $OUTPUT"
echo ""
echo "Summary:"
wc -l "$OUTPUT"
