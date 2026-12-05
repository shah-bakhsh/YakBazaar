#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v dart >/dev/null 2>&1; then
  echo "Dart SDK not found. Verify Flutter is installed: flutter doctor"
  exit 1
fi

if [[ -z "${OPENAI_API_KEY:-}" ]]; then
  read -r -s -p "Enter OpenAI API key (server-side only, hidden): " OPENAI_API_KEY
  printf '\n'
  if [[ -z "$OPENAI_API_KEY" ]]; then
    echo "No API key supplied. AI mode needs provider credentials."
    exit 1
  fi
  export OPENAI_API_KEY
fi

echo "Starting local Yak Assistant Dart gateway..."
dart run server/bin/server.dart
