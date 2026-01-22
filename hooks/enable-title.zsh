# Source this file before running Claude to enable terminal title updates
# Usage: source ~/.claude/skills/terminal-status/hooks/enable-title.zsh && claude

# Disable oh-my-zsh auto title
DISABLE_AUTO_TITLE="true"

# Disable powerlevel10k title
POWERLEVEL9K_DISABLE_TERM_TITLE="true"

# Remove any existing title-setting precmd hooks
add-zsh-hook -d precmd _terminal_title_precmd 2>/dev/null || true

# Function to read our desired title from state file
_claude_title_precmd() {
    local state_file="$HOME/.claude/skills/terminal-status/hooks/state.tmp"
    local title_file="$HOME/.claude/skills/terminal-status/hooks/title.tmp"

    if [[ -f "$title_file" ]]; then
        local title="$(<"$title_file")"
        print -Pn "\e]0;${title}\a"
    fi
}

# Register our precmd hook (runs after prompt is displayed)
autoload -Uz add-zsh-hook
add-zsh-hook precmd _claude_title_precmd

echo "Terminal title management enabled. Run 'claude' to start."
