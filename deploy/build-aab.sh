#!/usr/bin/env bash
# Genera el .aab firmado para subirlo a Google Play (prueba interna).
#
#   API_BASE_URL=https://macrobuddy-api.onrender.com bash deploy/build-aab.sh
#
# Requiere frontend/android/key.properties (ver key.properties.example).
# Sube el número de build en pubspec.yaml (version: x.y.z+N) antes de cada
# subida: Play rechaza un versionCode repetido.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FRONTEND="$ROOT/frontend"

if [[ -z "${API_BASE_URL:-}" ]]; then
  echo "Falta API_BASE_URL (ej. https://macrobuddy-api.onrender.com)" >&2
  exit 1
fi
if [[ ! -f "$FRONTEND/android/key.properties" ]]; then
  echo "Falta frontend/android/key.properties. Copia key.properties.example y llénalo." >&2
  exit 1
fi

cd "$FRONTEND"
flutter pub get
flutter build appbundle --release --dart-define=API_BASE_URL="$API_BASE_URL"

echo "> Listo: $FRONTEND/build/app/outputs/bundle/release/app-release.aab"
