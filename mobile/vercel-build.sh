#!/usr/bin/env bash
set -euo pipefail

API_BASE_URL="https://proyectogavac-production-5d885b13.up.railway.app"
RECAPTCHA_SITE_KEY="6LcpyiAuAAAAAGvYdozgsn1XqtQNAOceqFVWQbh7"

FLUTTER_DIR="${HOME}/.cache/flutter"
if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  mkdir -p "${HOME}/.cache"
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${PATH}"
flutter config --enable-web

flutter pub get

flutter build web --release \
  "--dart-define=API_BASE_URL=${API_BASE_URL}" \
  "--dart-define=RECAPTCHA_SITE_KEY=${RECAPTCHA_SITE_KEY}"
