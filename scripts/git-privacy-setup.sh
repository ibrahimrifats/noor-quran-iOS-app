#!/bin/sh
# One-time setup per clone: commits from this repo carry your name only.
#   - turns on the hooks in .githooks/ (git does not do this by itself)
#   - sets this repo's email to empty, overriding your global email here only
# Usage: scripts/git-privacy-setup.sh ["Name to show"]
set -e
cd "$(git rev-parse --show-toplevel)"

git config core.hooksPath .githooks
chmod +x .githooks/pre-commit .githooks/commit-msg .githooks/pre-push

if [ -n "$1" ]; then
  git config user.name "$1"
fi
name=$(git config user.name || true)
[ -n "$name" ] || { echo "Set a name: scripts/git-privacy-setup.sh \"Your Name\""; exit 1; }

git config user.email ""
# Never let a push or a rebase quietly fall back to the global email.
git config user.useConfigOnly true

echo "✔ git privacy on: commits here will show as \"$name <>\" (name only)."
