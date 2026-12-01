#!/bin/sh
# Points git at the versioned hooks/ directory so pre-commit runs `make check`.
set -e
cd "$(git rev-parse --show-toplevel)"
chmod +x hooks/*
git config core.hooksPath hooks
echo "Git hooks installed (core.hooksPath=hooks)."
