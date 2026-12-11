#!/usr/bin/env bash
# Export the single-threaded Web build after tools/ci/validate.sh imports the project.
set -euo pipefail
: "${GODOT:?Set GODOT to the Godot executable (tools/ci/setup_godot.sh prints it)}"

mkdir -p build/web ci-logs
rm -f -- build/web/index.*
if ! timeout 900 "$GODOT" --headless --path . --export-release Web build/web/index.html > ci-logs/web-export.log 2>&1; then
  echo "::error::Web export failed"
  tail -n 60 ci-logs/web-export.log
  exit 1
fi
if grep -E '^ERROR|SCRIPT ERROR' ci-logs/web-export.log; then
  echo "::error::Errors during Web export"
  exit 1
fi

for extension in html js wasm pck; do
  if [ ! -s "build/web/index.$extension" ]; then
    echo "::error::Missing Web export file build/web/index.$extension"
    exit 1
  fi
done

# Open the exported pack from an empty directory to verify the menu and all
# catalog scenes, including the playable test variants.
pack_file="$(pwd)/build/web/index.pck"
pack_checker="$(pwd)/tools/ci/check_pack.gd"
pack_check_dir="$(mktemp -d)"
trap 'rmdir "$pack_check_dir"' EXIT
if ! (cd "$pack_check_dir" && timeout 120 "$GODOT" --headless --main-pack "$pack_file" --script "$pack_checker") > ci-logs/web-pack-check.log 2>&1; then
  echo "::error::Web pack did not load"
  cat ci-logs/web-pack-check.log
  exit 1
fi
if ! grep -q 'PACK CHECK PASSED' ci-logs/web-pack-check.log || grep -qE '^ERROR|^WARNING|SCRIPT ERROR' ci-logs/web-pack-check.log; then
  echo "::error::Web pack check reported errors"
  cat ci-logs/web-pack-check.log
  exit 1
fi
grep 'PACK CHECK PASSED' ci-logs/web-pack-check.log
du -sh build/web
echo "WEB EXPORT PASSED: build/web/index.html"
