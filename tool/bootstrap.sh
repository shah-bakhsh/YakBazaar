#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter create --platforms=android,linux,web --org com.yakbazaar --project-name yakbazaar .
rm -f test/widget_test.dart
flutter pub get
flutter analyze
flutter test
printf '\nFlutter scaffolding generated. Start with --dart-define-from-file=.env.local (create locally, never commit).\n'
