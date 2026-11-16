#!/usr/bin/env bash
set -euo pipefail

# Install a clean stable Flutter SDK in the build container.
export FLUTTER_HOME="/tmp/flutter"
if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_HOME"
fi
export PATH="$FLUTTER_HOME/bin:$PATH"
export PUB_CACHE="/tmp/.pub-cache"
export CI=true

flutter config --enable-web
flutter precache --web

# Generate the standard Flutter web host files because this repository was
# initially created for mobile and intentionally has no committed web folder.
flutter create . --platforms=web --project-name=fitcheck

flutter pub get
flutter build web --release --dart-define=FITCHECK_DEMO=true

test -f build/web/index.html
echo "FitCheck web preview built successfully."
