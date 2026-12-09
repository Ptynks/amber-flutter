#!/usr/bin/env bash
# Build base APK bằng Shorebird rồi cất ra dist/ để `flutter build apk` không ghi đè.
# Dùng: tool/release.sh <build-number>   (vd: tool/release.sh 11)
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.shorebird/bin:$PATH"

BN="${1:?thiếu build-number, vd: tool/release.sh 11}"
VER="$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | head -1)"
NAME="${VER%%+*}+${BN}"
OUT="dist/amber-${NAME}.apk"

# Ghi số version hiển thị ở Cài đặt (Dart constant, patch OTA vẫn cập nhật được).
sed -i "s|^const String appVersion = .*|const String appVersion = '${VER%%+*} (${BN})';|" \
  lib/core/config/app_info.dart

shorebird release android --artifact apk --target-platform android-arm64 --build-number "$BN"

mkdir -p dist
cp build/app/outputs/flutter-apk/app-release.apk "$OUT"

# APK phải mang engine Shorebird (chứa log "[shorebird]"), nếu không thì không nhận OTA.
# grep -c (không phải -q) để không bị SIGPIPE làm fail pipeline dưới pipefail.
N=$(unzip -p "$OUT" lib/arm64-v8a/libflutter.so | strings -a | grep -c "\[shorebird\]")
if [ "$N" -eq 0 ]; then
  echo "LỖI: $OUT dùng engine Flutter thường → sẽ KHÔNG nhận hot update." >&2
  exit 1
fi

echo "OK: $OUT ($(du -h "$OUT" | cut -f1)) md5=$(md5sum "$OUT" | cut -d' ' -f1)"
