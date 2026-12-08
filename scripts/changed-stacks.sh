#!/usr/bin/env bash
# Prints `stacks=<json array>` of stack folders changed between two git refs.
# A change under terraform/modules/ marks every stack as changed.
# Only folders with .tf files count, so placeholder phases are skipped.
set -euo pipefail
base="$1"; head="$2"

changed=$(git diff --name-only "$base" "$head")

all_stacks() {
  for d in terraform/stacks/*/; do
    ls "$d"*.tf >/dev/null 2>&1 && basename "$d"
  done
}

if grep -q '^terraform/modules/' <<<"$changed"; then
  stacks=$(all_stacks)
else
  stacks=$(grep -oE '^terraform/stacks/[^/]+' <<<"$changed" | cut -d/ -f3 | sort -u | while read -r s; do
    ls "terraform/stacks/$s/"*.tf >/dev/null 2>&1 && echo "$s"
  done || true)
fi

printf 'stacks=%s\n' "$(printf '%s\n' $stacks | sort | python3 -c 'import sys,json;print(json.dumps([l.strip() for l in sys.stdin if l.strip()]))')"
