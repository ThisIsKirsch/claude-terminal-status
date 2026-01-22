#!/usr/bin/env bash
# Wrapper for PreToolUse hook - reads JSON from stdin and extracts tool info
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

# Read hook input from stdin
input=$(cat)

# Extract tool name and input from JSON
tool_name=$(echo "$input" | jq -r '.tool_name // empty' 2>/dev/null || echo "")
tool_input=$(echo "$input" | jq -c '.tool_input // {}' 2>/dev/null || echo "{}")

# Call the main script with extracted data
"${SCRIPT_DIR}/update-terminal-title.sh" pre "$tool_name" "$tool_input"
