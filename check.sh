#!/usr/bin/env bash
# Test the library and run the local examples without starting listeners.
set -euo pipefail
cd "$(dirname "$0")"
# what one process saved in SQLite is read by another (needs libsqlite3.so.0)
bash tools/restart_test.sh
python3 -I docs/check_snippets.py
# the public API is what docs/API.txt says (regenerate with `bash tools/api.sh > docs/API.txt`)
diff -u docs/API.txt <(bash tools/api.sh)
# what startproject writes is what tools/scaffold holds (regenerate with `python3 -I tools/scaffold.py > src/scaffold.yx`)
diff -u src/scaffold.yx <(python3 -I tools/scaffold.py)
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
targets=()
for manifest in examples/*/yerux.toml; do targets+=("${manifest%/yerux.toml}"); done
while IFS= read -r file; do targets+=("$file"); done < <(grep -rlE '^test "' src tests --include='*.yx' | sort)
printf '%s\0' "${targets[@]}" | xargs -0 -P "$jobs" -I {} bash -c 'set -euo pipefail; run_one "$@"' _ {} "$logs"
# every test block that is written must have run and passed
declared="$(grep -rhE '^test "' src tests examples --include='*.yx' | wc -l)"
passed="$(cat "$logs"/* | sed -n 's/^test result: ok\. \([0-9]*\) passed.*/\1/p' | awk '{n+=$1} END {print n+0}')"
echo "test blocks: $declared declared, $passed passed"
[[ "$declared" -eq "$passed" ]]
rm -rf "$logs"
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
