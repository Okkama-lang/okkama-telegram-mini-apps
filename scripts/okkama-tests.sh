#!/usr/bin/env bash
# A clean Blade project with a copy of this repository as pkg/miniapps and the
# sample backend as its program: blade sync and build, then the suites
# (WebTestClient, no sockets). Needs `okkama` and `blade` (0.7.5) on PATH.
# OKKAMA_MINIAPPS_CHECK_ONLY=1 stops after blade sync and type-checks and lints
# every program.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
work="${OKKAMA_MINIAPPS_TEST_DIR:-$here/.test}/blade"
rm -rf "$work"
mkdir -p "$work/miniapps" "$work/app/src" "$work/app/tests"
(cd "$here" && git ls-files -co --exclude-standard | grep -v '^\.test/' | rsync -a --files-from=- ./ "$work/miniapps/")
cd "$work/app"
cat > blade.toml <<TOML
[module]
name = "backend"
version = "1.0.0"

[build]
entry = "src/main.ok"
output = "target/backend.spb"

[dependencies]
miniapps = { path = "../miniapps", version = "0.1.0" }
TOML
cp "$here/examples/backend.ok" src/main.ok
cp "$here/examples/sessions.ok" src/sessions.ok
cp "$here"/tests/*.ok tests/
blade sync
if [[ "${OKKAMA_MINIAPPS_CHECK_ONLY:-}" == 1 ]]; then
    for f in src/*.ok tests/*.ok; do
        echo "== okkama check + lint $f"
        okkama check "$f"
        okkama lint "$f"
    done
    exit 0
fi
blade build
for f in tests/*.ok; do
    echo "== $(basename "$f" .ok)"
    okkama run -t "$f"
done
