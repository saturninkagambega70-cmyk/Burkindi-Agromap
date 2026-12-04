#!/usr/bin/env bash
set -euo pipefail

# Build an Android APK with the backend URL baked in.
#
# Usage:
#   ./scripts/build_apk.sh
#       Auto-detects the computer's local IP and uses http://<ip>:3000/api.
#       The phone must be on the same Wi-Fi network.
#
#   ./scripts/build_apk.sh http://192.168.1.50:3000/api
#       Uses an explicit backend URL.
#
#   API_BASE_URL=https://api.example.com/api ./scripts/build_apk.sh
#       Uses a public HTTPS backend (recommended for distribution).
#
#   ./scripts/build_apk.sh https://api.example.com
#       The /api suffix is added automatically.

cd "$(dirname "$0")/.."

API_URL="${1:-${API_BASE_URL:-}}"

if [ -z "$API_URL" ]; then
  LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
  if [ -z "$LAN_IP" ]; then
    echo "Impossible de detecter l'adresse IP locale." >&2
    echo "Passez l'URL du serveur en argument, par exemple :" >&2
    echo "  ./scripts/build_apk.sh http://192.168.1.50:3000/api" >&2
    exit 1
  fi
  API_URL="http://${LAN_IP}:3000/api"
fi

# Normalize the URL: strip a trailing slash, then add /api when missing.
API_URL="${API_URL%/}"
case "$API_URL" in
  */api) ;;
  *) API_URL="${API_URL}/api" ;;
esac

echo "Backend utilise : ${API_URL}"
echo "Construction de l'APK..."

flutter build apk --release --dart-define=API_BASE_URL="${API_URL}"

echo
echo "APK pret : build/app/outputs/flutter-apk/app-release.apk"
echo
echo "Verifications :"
echo "  1. Le telephone et le serveur doivent etre sur le meme reseau (sauf URL publique)."
echo "  2. Ouvrez http://<ip-du-serveur>:3000/api/health dans le navigateur du telephone."
echo "  3. Autorisez le port 3000 dans le pare-feu du serveur si necessaire."
