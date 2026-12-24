#!/usr/bin/env bash
# GitHub MCP server wrapper: reads the token from gh keyring at launch, never stores it in config.
set -euo pipefail
if [ -z "${GITHUB_PERSONAL_ACCESS_TOKEN:-}" ] && command -v gh >/dev/null 2>&1; then
  GITHUB_PERSONAL_ACCESS_TOKEN="$(gh auth token 2>/dev/null || true)"
  export GITHUB_PERSONAL_ACCESS_TOKEN
fi
exec /home/maksim/.local/bin/github-mcp-server stdio --toolsets default,actions,git,notifications,labels "$@"
