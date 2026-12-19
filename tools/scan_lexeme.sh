#!/usr/bin/env bash
# Scan for unfinished markers — working-note words that signal a fragment needs attention.
#
# Name note (custos queue row H-6, custos #555): these are "unfinished markers".
# "Distressed lexemes" is kept for weight-carrying words; this script does not
# scan those. "REPLACE" was dropped: it is a word with weight, not a marker.
# Not a linter. A listening tool.
set -euo pipefail

ROOT="${1:-.}"

PATTERNS=(
  "TODO"
  "FIXME"
  "BROKEN"
  "placeholder"
  "fill this in"
  "TBD"
  "???"
  "UNKNOWN"
  "My Prima Terminal"
)

echo "Scanning for unfinished markers in: $ROOT"
echo ""

FOUND=0
for PATTERN in "${PATTERNS[@]}"; do
  EXTRA_OPTS=()
  if [[ "$PATTERN" = "My Prima Terminal" ]]; then
    EXTRA_OPTS+=(--exclude="000-thee-the-door.md")
  fi
  MATCHES=$(grep -rFin \
    --include="*.md" --include="*.sh" --include="*.yaml" --include="*.yml" --include="*.json" \
    ${EXTRA_OPTS[@]+"${EXTRA_OPTS[@]}"} \
    --exclude-dir=".git" \
    -- "$PATTERN" "$ROOT" \
    2>/dev/null || true)
  if [[ -n "$MATCHES" ]]; then
    echo "  [$PATTERN]"
    echo "$MATCHES" | sed 's/^/    /'
    echo ""
    FOUND=1
  fi
done

if [[ $FOUND -eq 0 ]]; then
  echo "No unfinished markers found."
fi

echo "---"
echo "Scan complete. Unfinished markers are invitations, not failures."
