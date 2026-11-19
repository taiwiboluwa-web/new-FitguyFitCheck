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

# Installable PWA shell: copy committed PWA assets after Flutter generates web/.
mkdir -p web/icons
cp pwa/manifest.json web/manifest.json
cp pwa/fitcheck-icon.svg web/icons/fitcheck-icon.svg
cp pwa/fitcheck-icon.svg web/icons/Icon-192.svg
# Raster Open Graph artwork: social crawlers are more reliable with PNG than SVG.
base64 -d pwa/fitcheck-icon-192.png.base64 > web/og-image.png
base64 -d pwa/fitcheck-icon-192.png.base64 > web/icons/Icon-192.png
cp web/icons/Icon-192.png web/icons/apple-touch-icon.png
cp pwa/install.js web/install.js
cp pwa/intro.js web/intro.js

python3 - <<'PY'
from pathlib import Path
p = Path("web/index.html")
html = p.read_text()
head = [
    '<link rel="manifest" href="manifest.json">',
    '<link rel="icon" type="image/svg+xml" href="icons/fitcheck-icon.svg">',
    '<link rel="apple-touch-icon" href="icons/apple-touch-icon.png">',
    '<meta name="theme-color" content="#2F0B59">',
    '<meta name="description" content="Discover styles, connect with tailors and preview your fit with FitCheck.">',
    '<link rel="canonical" href="https://fitcheck-one-theta.vercel.app/">',
    '<meta property="og:type" content="website">',
    '<meta property="og:site_name" content="FitCheck">',
    '<meta property="og:title" content="FitCheck — Find Your Fit. Own Your Style.">',
    '<meta property="og:description" content="Discover fashion, connect with tailors and preview your fit with FitCheck.">',
    '<meta property="og:url" content="https://fitcheck-one-theta.vercel.app/">',
    '<meta property="og:image" content="https://fitcheck-one-theta.vercel.app/og-image.png?v=2">',
    '<meta property="og:image:secure_url" content="https://fitcheck-one-theta.vercel.app/og-image.png?v=2">',
    '<meta property="og:image:type" content="image/svg+xml">',
    '<meta property="og:image:width" content="1024">',
    '<meta property="og:image:height" content="1024">',
    '<meta name="twitter:card" content="summary_large_image">',
    '<meta name="twitter:title" content="FitCheck — Find Your Fit. Own Your Style.">',
    '<meta name="twitter:description" content="Discover fashion, connect with tailors and preview your fit with FitCheck.">',
    '<meta name="twitter:image" content="https://fitcheck-one-theta.vercel.app/og-image.png?v=2">',
    '<meta name="apple-mobile-web-app-capable" content="yes">',
    '<meta name="apple-mobile-web-app-title" content="FitCheck">',
    '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">',
]
for line in head:
    if line not in html:
        html = html.replace("</head>", "  " + line + chr(10) + "</head>")
script = '<script src="install.js" defer></script>'
if script not in html:
    html = html.replace("</body>", "  " + script + chr(10) + "</body>")
intro = '<script src="intro.js" defer></script>'
if intro not in html:
    html = html.replace("</body>", "  " + intro + chr(10) + "</body>")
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
