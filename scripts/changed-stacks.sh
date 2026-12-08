#!/usr/bin/env bash
# Prints `stacks=<json array>` of stack folders changed between two git refs.
# A change under terraform/modules/ marks every stack as changed.
# Only folders with .tf files count, so placeholder phases are skipped.
set -euo pipefail
base="$1"; head="$2"

has_tf() {
  compgen -G "terraform/stacks/$1/*.tf" >/dev/null
}

changed=$(git diff --name-only "$base" "$head")

candidates=()
if grep -q '^terraform/modules/' <<<"$changed"; then
  for d in terraform/stacks/*/; do candidates+=("$(basename "$d")"); done
else
  while IFS= read -r s; do
    [ -n "$s" ] && candidates+=("$s")
  done < <(grep -oE '^terraform/stacks/[^/]+' <<<"$changed" | cut -d/ -f3 | sort -u || true)
fi

stacks=()
for s in "${candidates[@]+"${candidates[@]}"}"; do
  if has_tf "$s"; then stacks+=("$s"); fi
done

printf '%s\n' "${stacks[@]+"${stacks[@]}"}" | sort | python3 -c 'import sys,json;print("stacks="+json.dumps([l.strip() for l in sys.stdin if l.strip()]))'
