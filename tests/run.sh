#!/usr/bin/env bash
# tests/run.sh path/to/godot : the counted scene in the three renderers. Needs a screen.
G=$1; P=$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd); L=$(mktemp -d); bad=0
timeout 60 "$G" --headless --path "$P" --import >"$L/import" 2>&1
for m in forward_plus mobile gl_compatibility; do timeout 50 "$G" --path "$P" --rendering-method $m res://tests/known.tscn >"$L/$m" 2>&1 & done; wait
for m in forward_plus mobile gl_compatibility; do
  if grep -q 'KNOWN | OK' "$L/$m" && ! grep -v 'shader cache' "$L/$m" | grep -q 'SCRIPT ERROR\|Parse Error\|^ERROR'; then echo "ok   $m |$(grep 'with lights' "$L/$m" | cut -c6-)"; else bad=1; echo "FAIL $m"; grep -v '^ok\|^$' "$L/$m" | head -25 | cut -c1-260; fi
done; exit $bad
