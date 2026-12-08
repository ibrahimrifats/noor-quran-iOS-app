#!/bin/sh
# Keeps the module graph pointing one way (docs/architecture.md, "Modules"):
#   Feature* targets -> ports (NoorData, NoorAudio, NoorRecitation…), never
#                       NoorNetwork, NoorStorage or another Feature*
#   core targets     -> never a Feature*
#   NoorModel        -> nothing
# The compiler already limits imports to declared dependencies; this checks
# the declarations themselves in Package.swift, and names the offending line.
set -eu
cd "$(dirname "$0")/.."
manifest=Packages/NoorKit/Package.swift
status=0

fail() {
    echo "Module graph: $1" >&2
    status=1
}

# One target declaration per line in Package.swift (the format the manifest uses).
if grep -nE '\.target\(name: "Feature[A-Za-z]*".*"(NoorNetwork|NoorStorage|Feature[A-Za-z]*)"' "$manifest"; then
    fail "a feature uses ports only (no NoorNetwork, NoorStorage or other features)"
fi
if grep -nE '\.target\(name: "Noor[A-Za-z]*".*dependencies:.*"Feature' "$manifest"; then
    fail "core targets never depend on a feature"
fi
if grep -nE '\.target\(name: "NoorModel".*dependencies' "$manifest"; then
    fail "NoorModel depends on nothing"
fi
if grep -rnE '^import (NoorNetwork|NoorStorage)$' Packages/NoorKit/Sources/Feature* 2>/dev/null; then
    fail "a feature imports NoorNetwork or NoorStorage"
fi

[ "$status" -eq 0 ] && echo "Module graph OK"
exit "$status"
