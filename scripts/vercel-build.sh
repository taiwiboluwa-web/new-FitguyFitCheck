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

# model_viewer_plus ships the web component with the package. Load that local
# copy instead of depending on an unpinned third-party CDN at runtime.
python3 - <<'PY'
from pathlib import Path
p = Path("web/index.html")
html = p.read_text()
script = '<script type="module" src="./assets/packages/model_viewer_plus/assets/model-viewer.min.js" defer></script>'
if script not in html:
    html = html.replace("</head>", "  " + script + chr(10) + "</head>")
p.write_text(html)
PY

# Optional licensed, rigged GLB assets can be configured as Vercel build
# environment variables. Never put private credentials in these values.
AVATAR_ARGS=()
if [ -n "${FITCHECK_AVATAR_FEMININE_MODEL_URL:-}" ]; then
  AVATAR_ARGS+=(--dart-define=FITCHECK_AVATAR_FEMININE_MODEL_URL="$FITCHECK_AVATAR_FEMININE_MODEL_URL")
fi
if [ -n "${FITCHECK_AVATAR_MASCULINE_MODEL_URL:-}" ]; then
  AVATAR_ARGS+=(--dart-define=FITCHECK_AVATAR_MASCULINE_MODEL_URL="$FITCHECK_AVATAR_MASCULINE_MODEL_URL")
fi

flutter build web --release --dart-define=FITCHECK_DEMO=true "${AVATAR_ARGS[@]}"

test -f build/web/index.html
echo "FitCheck web preview built successfully."
