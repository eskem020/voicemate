#!/usr/bin/env bash
set -euo pipefail
SDK_DIR="${TMPDIR:-/tmp}/voicemate-flutter-sdk"
FLUTTER_REVISION="7ba05ddf9b7af365a5d690bd7c42718d74a17a75"
if [ ! -x "$SDK_DIR/bin/flutter" ]; then
  git init "$SDK_DIR"
  git -C "$SDK_DIR" remote add origin https://github.com/flutter/flutter.git
  git -C "$SDK_DIR" fetch --depth 1 origin tag 3.50.2
  git -C "$SDK_DIR" checkout --detach FETCH_HEAD
fi
test "$(git -C "$SDK_DIR" rev-parse HEAD)" = "$FLUTTER_REVISION"
export PATH="$SDK_DIR/bin:$PATH"
export CI=true
flutter config --no-analytics
flutter pub get
flutter build web --release --no-wasm-dry-run
