# shellcheck shell=bash
# Shared helpers for the fzf scripts in this directory.
# Source it (don't execute it):
#   source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/_fzf-common.sh"

# Absolute path of the calling script (safe for paths with spaces when quoted)
SELF=$(realpath "$0")

# Editor as an array so "code -w" / "nvim -p" style values work
read -r -a EDITOR_CMD <<< "${VISUAL:-${EDITOR:-vim}}"

# need CMD...: exit with a clear message if any required command is missing
need() {
    local missing=() c
    for c in "$@"; do command -v "$c" &>/dev/null || missing+=("$c"); done
    if (( ${#missing[@]} )); then
        echo "Error: missing required command(s): ${missing[*]}" >&2
        exit 1
    fi
}

# pick_cmd CMD...: print the first command that exists (e.g. bat vs batcat)
pick_cmd() {
    local c
    for c in "$@"; do command -v "$c" &>/dev/null && { echo "$c"; return 0; }; done
    return 1
}

BAT=$(pick_cmd bat batcat)
FD=$(pick_cmd fd fdfind)

# Pager for diffs: delta if available, else $PAGER / less -R.
# Inside an fzf preview ($FZF_PREVIEW_COLUMNS is set), disable paging and fit
# delta to the exact preview width without truncating wrapped lines.
show_diff() {
    if command -v delta &>/dev/null; then
        if [[ -n "$FZF_PREVIEW_COLUMNS" ]]; then
            delta --paging=never --width="$FZF_PREVIEW_COLUMNS" --wrap-max-lines=unlimited
        else
            delta
        fi
    elif [[ -n "$FZF_PREVIEW_COLUMNS" ]]; then
        cat
    else
        ${PAGER:-less -R}
    fi
}

# Common fzf key bindings for moving/toggling the preview window
FZF_PREVIEW_BINDS=(
    --bind "ctrl-down:change-preview-window(up,80%,wrap)"
    --bind "ctrl-up:change-preview-window(down,80%,wrap)"
    --bind "ctrl-right:change-preview-window(left,80%,wrap)"
    --bind "ctrl-left:change-preview-window(right,80%,wrap)"
    --bind "ctrl-/:toggle-preview"
)
PREVIEW_KEYS_HELP="CTRL-Arrows: move preview | CTRL-/: toggle preview"

# preview_file PATH [LINE]: directory listing, syntax-highlighted text, or binary info
preview_file() {
    local target="$1" line="${2:-}" info
    if [[ -d "$target" ]]; then
        echo "--- DIRECTORY CONTENTS ---"
        if command -v tree &>/dev/null; then
            tree -C "$target" | head -n 100
        else
            ls -F --color=always "$target"
        fi
        return
    fi
    if [[ ! -e "$target" ]]; then
        echo "--- FILE NOT FOUND ---"
        echo "$target"
        return
    fi
    info=$(file -b "$target")
    if [[ "${info,,}" == *text* || "${info,,}" == *source* || "${info,,}" == *empty* || "${info,,}" == *json* ]]; then
        if [[ -n "$BAT" ]]; then
            local bat_opts=(--color=always --style=numbers)
            if [[ -n "$FZF_PREVIEW_COLUMNS" ]]; then
                bat_opts+=(--wrap=character --terminal-width="$FZF_PREVIEW_COLUMNS")
            fi
            if [[ -n "$line" ]]; then
                "$BAT" "${bat_opts[@]}" --highlight-line "$line" "$target"
            else
                "$BAT" "${bat_opts[@]}" --line-range :500 "$target"
            fi
        else
            head -n 500 "$target"
        fi
    else
        echo "--- BINARY FILE ---"
        echo "Type: $info"
    fi
}
