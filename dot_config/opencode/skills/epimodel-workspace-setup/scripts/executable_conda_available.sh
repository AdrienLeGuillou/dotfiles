#!/usr/bin/env bash
# For each R package name given (as arguments or one per line on stdin, as
# printed by missing_deps.R), print "<package>\t<conda-forge version or NONE>".
# conda-forge names R packages "r-" + the lowercased name, dots kept
# (statnet.common -> r-statnet.common).
#
# Usage: missing_deps.R ... | cut -f1 | conda_available.sh
#        conda_available.sh tergm ergm.ego

set -u
if [ "$#" -gt 0 ]; then
  pkgs=("$@")
else
  mapfile -t pkgs
fi

for p in "${pkgs[@]}"; do
  [ -z "$p" ] && continue
  name="r-$(printf '%s' "$p" | tr '[:upper:]' '[:lower:]')"
  v=$(pixi search "$name" 2>/dev/null | awk '/^Version/ {print $2; exit}')
  printf '%s\t%s\n' "$p" "${v:-NONE}"
done
