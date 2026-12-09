#!/usr/bin/env bash
# Render docs/screenshots/banner.png (1280x640) từ tool/banner.html bằng Chromium headless.
# Dùng: tool/render_banner.sh
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="docs/screenshots/banner.png"
SRC="$(pwd)/tool/banner.html"
TMP_PROFILE="$(mktemp -d /tmp/amber-banner-XXXXXX)"
trap 'rm -rf "$TMP_PROFILE"' EXIT

chromium --headless --disable-gpu --no-sandbox \
  --user-data-dir="$TMP_PROFILE" \
  --window-size=1280,640 \
  --hide-scrollbars \
  --force-device-scale-factor=1 \
  --screenshot="$OUT" \
  "file://$SRC"

echo "Rendered: $OUT"
