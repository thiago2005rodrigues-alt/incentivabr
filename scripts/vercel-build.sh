#!/usr/bin/env bash
# Build do mockup Flutter web na Vercel (a Vercel não tem Flutter instalado).
set -euo pipefail

command -v unzip >/dev/null || dnf install -y unzip xz >/dev/null

FLUTTER_DIR="${HOME}/flutter"
if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi
export PATH="${FLUTTER_DIR}/bin:${PATH}"
flutter --version
flutter config --no-analytics --enable-web >/dev/null

cd app
flutter create . --platforms=web --project-name incentiva_br --org br.com.incentivabr
rm -f test/widget_test.dart
flutter pub get
# O motor gráfico (CanvasKit) vai junto com o site: não depende do CDN do Google e passa na CSP.
flutter build web --release --no-web-resources-cdn
