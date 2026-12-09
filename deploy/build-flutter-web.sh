#!/usr/bin/env bash
# Compila la app móvil (Flutter) como sitio web para abrirla desde un iPhone
# o cualquier navegador. La usa el sitio estático de Render (render.yaml),
# pero también funciona en tu compu:
#
#   API_BASE_URL=https://macrobuddy-api-0yhx.onrender.com bash deploy/build-flutter-web.sh
#
# Si no hay `flutter` en el PATH, descarga el SDK estable a .flutter-sdk/.
# Resultado: frontend/build/web
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FRONTEND="$ROOT/frontend"
FLUTTER_CHANNEL="${FLUTTER_CHANNEL:-stable}"

if [[ -z "${API_BASE_URL:-}" ]]; then
  echo "Falta API_BASE_URL (ej. https://macrobuddy-api-0yhx.onrender.com)" >&2
  exit 1
fi
# Render pasa solo el host (sin https://) cuando viene de `fromService`.
if [[ "$API_BASE_URL" != *"://"* ]]; then
  API_BASE_URL="https://$API_BASE_URL"
fi
echo "> API_BASE_URL=$API_BASE_URL"

if ! command -v flutter >/dev/null 2>&1; then
  SDK="$ROOT/.flutter-sdk"
  if [[ ! -x "$SDK/bin/flutter" ]]; then
    echo "> Descargando Flutter ($FLUTTER_CHANNEL)..."
    git clone --depth 1 -b "$FLUTTER_CHANNEL" https://github.com/flutter/flutter.git "$SDK"
  fi
  export PATH="$SDK/bin:$PATH"
fi

flutter --version
flutter config --no-analytics >/dev/null 2>&1 || true

cd "$FRONTEND"
flutter pub get
flutter build web --release \
  --dart-define=API_BASE_URL="$API_BASE_URL"

echo "> Listo: $FRONTEND/build/web"
