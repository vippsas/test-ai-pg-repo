#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${SCRIPT_DIR}/.claude/skills/new-vipps-project"
DEST="${HOME}/.claude/skills/new-vipps-project"

echo "Installing /new-vipps-project skill..."
mkdir -p "${DEST}"
cp -r "${SRC}/." "${DEST}/"
echo "Done. Restart Claude and run /new-vipps-project to get started."
