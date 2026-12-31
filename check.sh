#!/usr/bin/env bash
# Test the library and run the local examples without starting listeners.
# `YURT_CHECK_SHARD=2/4` runs only the second of four parts, as CI does on four machines; the parts together run
# everything, and the checks that are not test blocks are all in the first one.
set -euo pipefail
cd "$(dirname "$0")"
shard="${YURT_CHECK_SHARD:-1/1}"
part="${shard%/*}"
parts="${shard#*/}"
[[ "$part" =~ ^[1-9][0-9]*$ && "$parts" =~ ^[1-9][0-9]*$ && "$part" -le "$parts" ]] || { echo "YURT_CHECK_SHARD is PART/PARTS, not $shard" >&2; exit 2; }
if [[ "$part" == 1 ]]; then
  # what one process saved in SQLite is read by another (needs libsqlite3.so.0)
  bash tools/restart_test.sh
  python3 -I docs/check_snippets.py
  # the public API is what docs/API.txt says (regenerate with `bash tools/api.sh > docs/API.txt`)
  diff -u docs/API.txt <(bash tools/api.sh)
  # what startproject writes is what tools/scaffold holds (regenerate with `python3 -I tools/scaffold.py > src/scaffold.yx`)
  diff -u src/scaffold.yx <(python3 -I tools/scaffold.py)
fi
# `yerux test` compiles the whole program once per test block, on one processor, so
# the test files and the examples run side by side, each in its own process
jobs="${YURT_CHECK_JOBS:-$(getconf _NPROCESSORS_ONLN)}"
[[ "$jobs" -gt 4 ]] && jobs=4
logs="$(mktemp -d)"
run_one() {
  local log="$2/${1//\//_}" status=0 start=$SECONDS
  if [[ -d "$1" ]]; then
    (
      # chained by hand: `set -e` does not apply inside a list followed by `||`
      cd "$1" &&
        if [[ -d tests ]]; then yerux test src tests; else yerux test src; fi &&
        yerux run src/main.yx
    ) >"$log" 2>&1 || status=$?
  else
    yerux test "$1" >"$log" 2>&1 || status=$?
  fi
  printf '%s %s (%ss)\n' "$([[ $status == 0 ]] && echo done || echo FAILED)" "$1" "$((SECONDS - start))"
  if [[ $status != 0 ]]; then cat "$log"; return 1; fi
}
export -f run_one
declared_in() { grep -rhE '^test "' "$1" --include='*.yx' | wc -l || true; }
# every example and every file with tests, the ones with most test blocks first, each given to the part that has
# fewest so far
loads=()
for ((i = 0; i < parts; i++)); do loads[i]=0; done
targets=()
declared=0
while read -r count target; do
  least=0
  for ((i = 1; i < parts; i++)); do [[ "${loads[i]}" -lt "${loads[least]}" ]] && least=$i; done
  loads[least]=$((loads[least] + count + 1))
  if [[ $((least + 1)) == "$part" ]]; then
    targets+=("$target")
    declared=$((declared + count))
  fi
done < <(
  {
    for manifest in examples/*/yerux.toml; do echo "$(declared_in "${manifest%/yerux.toml}") ${manifest%/yerux.toml}"; done
    grep -rlE '^test "' src tests --include='*.yx' | while read -r file; do echo "$(declared_in "$file") $file"; done
  } | LC_ALL=C sort -k1,1nr -k2
)
printf '%s\0' "${targets[@]}" | xargs -0 -P "$jobs" -I {} bash -c 'set -euo pipefail; run_one "$@"' _ {} "$logs"
# every test block of this part must have run and passed
passed="$(cat "$logs"/* | sed -n 's/^test result: ok\. \([0-9]*\) passed.*/\1/p' | awk '{n+=$1} END {print n+0}')"
echo "test blocks of part $shard: $declared declared, $passed passed"
[[ "$declared" -eq "$passed" ]]
rm -rf "$logs"
if [[ "$part" == 1 ]]; then
  (cd bench && yerux build src/main.yx -o "$(mktemp -d)/bench")
  # a generated project builds and passes its tests
  root="$PWD"
  work="$(mktemp -d)"
  (
    cd "$work"
    yerux run "$root/tools/admin/src/main.yx" -- startproject blog "$root"
    cd blog
    yerux run src/main.yx -- startapp notes
    yerux lock
    yerux test src tests
    yerux run src/main.yx -- migrate
  )
  rm -rf "$work"
fi
