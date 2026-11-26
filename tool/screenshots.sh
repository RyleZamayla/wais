#!/bin/bash
# Takes the store screenshots on one device and puts them in a phone frame.
#   tool/screenshots.sh android [device-id]    (default emulator-5554)
#   tool/screenshots.sh ios <simulator-udid>
# Output: store_screenshots/<platform>/raw (the app's own screen) and /framed (inside a phone body).
set -e
cd "$(dirname "$0")/.."
platform="$1"; device="${2:-emulator-5554}"
out="store_screenshots/$platform"
rm -rf "$out/raw" "$out/framed"; mkdir -p "$out/raw" "$out/framed"
SHOTS_DIR="$PWD/$out/raw" flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/screenshots_test.dart -d "$device" ${FLUTTER_DRIVE_FLAGS:-}
python3 tool/frame_shots.py "$platform" "$out/raw" "$out/framed"
echo "DONE $platform"
