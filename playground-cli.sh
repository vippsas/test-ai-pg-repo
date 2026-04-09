#!/usr/bin/env bash
# playground-cli.sh — scaffold and set up Vipps AI Playground projects
# Pinned versions (last verified 2026-03-24):
#   vite: 6.3.1
#   tailwindcss: 3.x (v4 removed the `init` command; upgrade requires migration)
#   node (Dockerfile): 20.19.0-alpine
#   nginx (Dockerfile): nginxinc/nginx-unprivileged:1.27.4-alpine
# To upgrade: bump version in skeleton/Dockerfile too, test scaffold end-to-end, update date above.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKELETON_DIR="$SCRIPT_DIR/skeleton"

usage() {
  echo "Usage:"
  echo "  $0 init <app-name>       Scaffold a new project locally"
  echo "  $0 github-init <name>    Create GitHub repo + set up Azure credentials via vce-infra"
  echo "  $0 deploy                Trigger deployment workflow (run from inside project)"
  exit 1
}

# -----------------------------------------------------------------------
# init — scaffold a new project locally
# -----------------------------------------------------------------------
cmd_init() {
  APP_NAME="${1:-}"
  if [[ -z "$APP_NAME" ]]; then
    read -r -p "App name: " APP_NAME
  fi

  if [[ -z "$APP_NAME" ]]; then
    echo "Error: app name is required" >&2
    exit 1
  fi

  if [[ ! "$APP_NAME" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]]; then
    echo "Error: app name must be lowercase, start with a letter, and contain only letters, numbers, and hyphens (e.g. my-app)" >&2
    exit 1
  fi

  TARGET_DIR="$(pwd)/$APP_NAME"

  if [[ -e "$TARGET_DIR" ]]; then
    echo "Error: '$TARGET_DIR' already exists" >&2
    exit 1
  fi

  echo "Scaffolding $APP_NAME..."

  # Step 1: Vite + React + TypeScript (pinned)
  npm create "vite@6.3.1" "$APP_NAME" -- --template react-ts

  cd "$TARGET_DIR"

  # Step 2: Tailwind CSS (official setup — pinned to v3; v4 removed the init command)
  npm install -D tailwindcss@3 postcss autoprefixer
  npx tailwindcss init -p

  # Patch tailwind config content array (init creates .js or .ts depending on version)
  for tw_config in tailwind.config.ts tailwind.config.js; do
    if [[ -f "$tw_config" ]]; then
      perl -pi -e 's|content: \[\]|content: ["./index.html", "./src/**/*.{ts,tsx}"]|' "$tw_config"
      break
    fi
  done

  # Add Tailwind directives to src/index.css
  {
    printf '@tailwind base;\n@tailwind components;\n@tailwind utilities;\n\n'
    cat src/index.css
  } > src/index.css.tmp && mv src/index.css.tmp src/index.css

  # Step 3: Test dependencies
  npm install -D vitest @testing-library/react @testing-library/jest-dom jsdom

  # Step 4: Copy Vipps-specific skeleton files
  cp -r "$SKELETON_DIR/." .

  # Step 5: Rename __APP_NAME__ directories (deepest first)
  find . -depth -type d -name "*__APP_NAME__*" | while read -r dir; do
    mv "$dir" "${dir//__APP_NAME__/$APP_NAME}"
  done

  # Step 6: Rename __APP_NAME__ files
  find . -type f -name "*__APP_NAME__*" | while read -r f; do
    mv "$f" "${f//__APP_NAME__/$APP_NAME}"
  done

  # Step 7: Substitute __APP_NAME__ in file contents
  find . -type f | xargs perl -pi -e "s/__APP_NAME__/$APP_NAME/g"

  echo ""
  echo "Done! Your project is ready at ./$APP_NAME"
  echo ""
  echo "Next steps:"
  echo "  cd $APP_NAME"
  echo "  npm run dev"
  echo ""
  echo "When ready to set up GitHub + Azure credentials:"
  echo "  playground-cli github-init $APP_NAME"
}

# -----------------------------------------------------------------------
# github-init — create GitHub repo + set up Azure credentials via vce-infra
# -----------------------------------------------------------------------
cmd_github_init() {
  if ! command -v gh &>/dev/null; then
    echo "Error: gh CLI is not installed. Install it from https://cli.github.com" >&2
    exit 1
  fi

  REPO_NAME="${1:-}"
  if [[ -z "$REPO_NAME" ]]; then
    read -r -p "Repo name (e.g. my-ai-app): " REPO_NAME
  fi

  USER_EMAIL="${2:-}"
  if [[ -z "$USER_EMAIL" ]]; then
    read -r -p "Your Vipps email (for Slack notification): " USER_EMAIL
  fi

  if [[ -z "$REPO_NAME" || -z "$USER_EMAIL" ]]; then
    echo "Error: repo name and email are required" >&2
    exit 1
  fi

  echo "Triggering GitHub repo creation for vippsas/$REPO_NAME..."
  echo "You will get a Slack message at $USER_EMAIL when it's done."
  echo ""

  gh workflow run "Create AI Playground repository with SPN" \
    --repo vippsas/vce-infra \
    -f repoName="$REPO_NAME" \
    -f userEmail="$USER_EMAIL"

  echo ""
  echo "Workflow triggered. Watch progress:"
  echo "  gh run list --repo vippsas/vce-infra --workflow='Create AI Playground repository with SPN'"
}

# -----------------------------------------------------------------------
# deploy — trigger build + deploy workflow from inside a project
# -----------------------------------------------------------------------
cmd_deploy() {
  if ! command -v gh &>/dev/null; then
    echo "Error: gh CLI is not installed. Install it from https://cli.github.com" >&2
    exit 1
  fi

  if ! git remote get-url origin &>/dev/null; then
    echo "Error: no git remote found. Push your project to GitHub first." >&2
    exit 1
  fi

  REMOTE=$(git remote get-url origin)
  REPO=$(echo "$REMOTE" | perl -pe 's|.*github\.com[/:]||; s|\.git$||')

  echo "Deploying $REPO to UAT..."

  gh workflow run build-and-publish.yml --repo "$REPO"

  echo ""
  echo "Workflow triggered. Watch progress:"
  echo "  gh run watch --repo $REPO"
}

# -----------------------------------------------------------------------
# main
# -----------------------------------------------------------------------
cmd="${1:-}"
case "$cmd" in
  init)          cmd_init "${2:-}" ;;
  github-init)   cmd_github_init "${2:-}" "${3:-}" ;;
  deploy)        cmd_deploy ;;
  *)             usage ;;
esac
