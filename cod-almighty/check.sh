#!/usr/bin/env bash
# Format, lint, type-check, test, simulate and build. Stops at the first failure.
# LUAU_DEFS must point at luau-lsp's Roblox type definitions (globalTypes.d.luau).
set -euo pipefail
cd "$(dirname "$0")"
stylua --check src tests
selene src tests
rojo sourcemap default.project.json -o sourcemap.json
out=$(luau-lsp analyze --definitions="${LUAU_DEFS:?set LUAU_DEFS}" --sourcemap=sourcemap.json --flag:LuauSolverV2=true src 2>&1 | grep -v '^\[INFO\]\|^\[WARN\]' || true)
if [ -n "$out" ]; then echo "$out"; exit 1; fi
echo "Type-check: no errors"
lune run tests/run
lune run tests/sim
rojo build -o CodAlmighty.rbxlx
