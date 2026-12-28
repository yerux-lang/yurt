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
yerux test src tests
for manifest in examples/*/yerux.toml; do
  (
    cd "${manifest%/yerux.toml}"
    if [[ -d tests ]]; then yerux test src tests; else yerux test src; fi
    yerux run src/main.yx
  )
done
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
