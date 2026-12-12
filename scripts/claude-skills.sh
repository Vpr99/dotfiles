#!/usr/bin/env bash
# Set skillOverrides in ~/.claude/settings.json for this machine: the shared
# ones from claude/settings.json, plus "off" for skills that can't work here.
# Every listed skill's description rides on every request, so a skill that
# never fires on this machine is pure cost.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="$HOME/.claude/settings.json"

off=()
# NPS work skills: only where the NPS harness is checked out.
[ -d "$HOME/code/nps" ] || off+=(aip-160-filtering buf-protos designing-go-libraries typesafe-ai)
# simplicity-review runs codex.
command -v codex >/dev/null || off+=(simplicity-review)

tmp="$(mktemp "$dest.XXXXXX")"
/usr/bin/jq --slurpfile base "$DOTFILES/claude/settings.json" \
  '.skillOverrides = (($base[0].skillOverrides // {}) + ($ARGS.positional | map({(.): "off"}) | add // {}))' \
  "$dest" --args ${off[@]+"${off[@]}"} > "$tmp"
mv "$tmp" "$dest"
echo "  skills off here: ${off[*]:-none}"
