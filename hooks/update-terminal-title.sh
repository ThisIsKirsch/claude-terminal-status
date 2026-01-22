#!/usr/bin/env bash
# Terminal status hook - updates terminal title based on Claude's state
# Shows current task + action, with star when waiting for user input

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
STATE_FILE="${SCRIPT_DIR}/state.tmp"
TITLE_FILE="${SCRIPT_DIR}/title.tmp"

# Arguments passed by hook system
ACTION="${1:-}"      # session, pre, post
TOOL_NAME="${2:-}"   # Tool name
TOOL_INPUT="${3:-}"  # JSON input

# Set terminal title via OSC escape sequence
set_title() {
    local title="$1"
    local esc_seq
    esc_seq=$(printf '\033]0;%s\007' "$title")

    # Write to title file for backup/debugging
    echo "$title" > "$TITLE_FILE"

    # Use TTY env var if set (captures user's actual terminal before Claude starts)
    if [ -n "${TTY:-}" ] && [ -w "$TTY" ]; then
        printf '%s' "$esc_seq" > "$TTY" 2>/dev/null && return
    fi

    # Fallback to /dev/tty
    if [ -w /dev/tty ]; then
        printf '%s' "$esc_seq" > /dev/tty 2>/dev/null && return
    fi
}

# Read current task from state file
get_task() {
    if [ -f "$STATE_FILE" ]; then
        grep "^task=" "$STATE_FILE" 2>/dev/null | cut -d= -f2- || echo "Working"
    else
        echo "Working"
    fi
}

# Save current task to state file
save_task() {
    echo "task=$1" > "$STATE_FILE"
}

# Extract filename from path
get_basename() {
    local path="$1"
    basename "$path" 2>/dev/null || echo "file"
}

# Map tool to human-readable action
get_action_text() {
    local tool="$1"
    local input="$2"

    case "$tool" in
        Read)
            local file_path
            file_path=$(echo "$input" | jq -r '.file_path // empty' 2>/dev/null || echo "")
            if [ -n "$file_path" ]; then
                echo "Reading $(get_basename "$file_path")"
            else
                echo "Reading file"
            fi
            ;;
        Edit)
            local file_path
            file_path=$(echo "$input" | jq -r '.file_path // empty' 2>/dev/null || echo "")
            if [ -n "$file_path" ]; then
                echo "Editing $(get_basename "$file_path")"
            else
                echo "Editing file"
            fi
            ;;
        Write)
            local file_path
            file_path=$(echo "$input" | jq -r '.file_path // empty' 2>/dev/null || echo "")
            if [ -n "$file_path" ]; then
                echo "Writing $(get_basename "$file_path")"
            else
                echo "Writing file"
            fi
            ;;
        Bash)
            local desc
            desc=$(echo "$input" | jq -r '.description // empty' 2>/dev/null || echo "")
            if [ -n "$desc" ]; then
                if [ ${#desc} -gt 30 ]; then
                    echo "${desc:0:27}..."
                else
                    echo "$desc"
                fi
            else
                echo "Running command"
            fi
            ;;
        Grep)
            echo "Searching code"
            ;;
        Glob)
            echo "Finding files"
            ;;
        Task)
            local desc
            desc=$(echo "$input" | jq -r '.description // empty' 2>/dev/null || echo "")
            if [ -n "$desc" ]; then
                echo "Agent: $desc"
            else
                echo "Running agent"
            fi
            ;;
        WebFetch)
            echo "Fetching URL"
            ;;
        WebSearch)
            echo "Searching web"
            ;;
        TodoWrite)
            echo "Planning"
            ;;
        AskUserQuestion)
            echo "Asking question"
            ;;
        Skill)
            local skill
            skill=$(echo "$input" | jq -r '.skill // empty' 2>/dev/null || echo "")
            if [ -n "$skill" ]; then
                echo "Using $skill"
            else
                echo "Using skill"
            fi
            ;;
        EnterPlanMode)
            echo "Entering plan mode"
            ;;
        ExitPlanMode)
            echo "Exiting plan mode"
            ;;
        *)
            echo "$tool"
            ;;
    esac
}

# Main logic
case "$ACTION" in
    session)
        save_task "Ready"
        set_title "Claude: Ready"
        ;;
    pre)
        task=$(get_task)
        action=$(get_action_text "$TOOL_NAME" "$TOOL_INPUT")
        set_title "Claude: $task > $action"

        # If TodoWrite, extract the in_progress task for future use
        if [ "$TOOL_NAME" = "TodoWrite" ]; then
            new_task=$(echo "$TOOL_INPUT" | jq -r '[.todos[] | select(.status=="in_progress") | .content][0] // empty' 2>/dev/null || echo "")
            if [ -n "$new_task" ]; then
                if [ ${#new_task} -gt 40 ]; then
                    new_task="${new_task:0:37}..."
                fi
                save_task "$new_task"
            fi
        fi

        # If AskUserQuestion, add star immediately
        if [ "$TOOL_NAME" = "AskUserQuestion" ]; then
            set_title "* Claude: $task > Asking question"
        fi
        ;;
    post)
        task=$(get_task)
        set_title "* Claude: $task"
        ;;
esac

exit 0
