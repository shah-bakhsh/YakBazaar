#!/usr/bin/env bash
set -euo pipefail
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define-from-file=.env.local
