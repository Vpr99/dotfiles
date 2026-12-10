#!/bin/sh
# Flags emil-* skills that the router table or skillOverrides misses, and table rows whose skill is gone.
dir="$HOME/.agents/skills"
settings="$HOME/.claude/settings.json"
status=0
for d in "$dir"/emil-*/; do
  name=$(basename "$d")
  grep -q "skills/$name/SKILL.md" "$dir/emil/SKILL.md" || { echo "not in router: $name"; status=1; }
  [ "$(jq -r --arg n "$name" '.skillOverrides[$n] // empty' "$settings")" = off ] || { echo "not off in settings: $name"; status=1; }
done
for name in $(grep -o 'skills/emil-[a-z-]*/SKILL.md' "$dir/emil/SKILL.md" | cut -d/ -f2); do
  [ -f "$dir/$name/SKILL.md" ] || { echo "router names a missing skill: $name"; status=1; }
done
[ $status = 0 ] && echo "emil router OK"
exit $status
