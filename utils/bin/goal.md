# Enhancement of tmux-switch

# Features
Current tmux-switch shows all the sessions of tmux and using fzf so that user can easy filter to choose which one they would like to attach.

Give some proprosal, that not only shows all the sessions but also a small preview window for the selected session so that user can be easier to know what session they are choosing.

please keep update this file and in the Proprosals paragraph, so that we can keep in the same page and continue discussing about this.

# Proposals


Note: `fzf --preview` runs a command per highlighted line, so every option below is a variation of what that command shows. The "NEW SESSION" entry needs a special-case (static text).

## Proposal A: Live pane capture (simplest, recommended start)
- Preview: `tmux capture-pane -ep -t "{session}"` (active pane of the active window, with colors).
- Layout: `--preview-window=right:60%:wrap`, with `--ansi`.
- Pros: shows exactly what you were doing. About 3 lines of change. No dependencies.
- Cons: only the active pane. No overview of the session's structure.

## Proposal B: Structure summary + pane capture (recommended)
- Preview top: session info (windows list, with `*` on the active one, pane count, attached/detached, last activity, cwd) from `tmux list-windows -t S -F ...`.
- Preview bottom: the capture-pane output of the active pane.
- Also adds a richer list line: `name  (3 windows, attached)`.
- Pros: the context you need to identify a session (what's running, where) plus a visual. 
- Cons: a small helper function is needed (the script re-invoked with an internal `--preview NAME` flag, so it stays a single file).

## Proposal C: Window-by-window preview
- Same as B, but key bindings (`alt-left`/`alt-right`, or `ctrl-n`/`ctrl-p`) cycle which window of the session is previewed.
- Pros: can inspect every window without attaching.
- Cons: more complex (fzf `reload`/state via temp file). Probably overkill.

## Proposal D: Adaptive layout and extras (add-ons to A/B)
- `--preview-window=right:60%,<80cols → down:50%` via `--preview-window 'right,60%,border-left' ` plus `up/down` fallback when the terminal is narrow.
- `ctrl-/` toggles the preview. `ctrl-x` kills the highlighted session (with `reload`).
- Pre-select the current session; show a `*` marker for attached sessions.
- Increase `--height` from 40% to ~60% so the preview is readable.

## Recommendation
Implement **B** with the toggle from **D** (`ctrl-/`) and a taller window. A is a fallback if you want minimal change. C can come later.

## Open questions
1. A, B, or B+D?
2. Preview on the right or below? (right is better for wide terminals)
3. Is the kill-session key (`ctrl-x`) wanted?
4. Should the "NEW SESSION" entry stay at the top?

No code has been changed yet; tell me which option and I'll implement it.

## Decisions (round 2) and status
- Chosen: **B + D**. Preview position is configurable, default **down**: `-p/--preview-position {down,up,left,right}` or env `TMUX_SWITCH_PREVIEW_POSITION`.
- No kill-session key. "NEW SESSION" stays at the top.
- Implemented in `tmux-switch`: session summary plus pane capture preview (an internal `--preview NAME` mode), `ctrl-/` toggles preview, height 70%, list shows window count and detached state.
- Not done from D: narrow-terminal fallback and preselecting the current session.
- Status: syntax checked (`bash -n`), but not run interactively (tmux is blocked in my sandbox). Please try it and report issues.

## Final state (round 3)
- Preview position: **below** (default; `-p`/`TMUX_SWITCH_PREVIEW_POSITION` still override). fzf uses the full terminal.
- List is a session/window tree; selecting a window row selects that window, then attaches or switches to its session. Current session is bold green with `* current`. "NEW SESSION" stays on top.
- Typing filters while keeping the tree (own substring matching via `--list`, all words must match session or window name).
- Preview: session/window/pane/path info plus a colored capture of the active pane. `ctrl-/` toggles it.
- Tried and dropped: pane-layout drawing, fzf in the left column only.
- Not verified interactively (tmux blocked in my sandbox); only `bash -n` and mock tests.
